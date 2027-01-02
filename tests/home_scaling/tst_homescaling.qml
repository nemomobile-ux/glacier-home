import QtQuick
import QtTest
import Nemo
import "../../src/qml/mainscreen"

// The scaling of glacier-settings (Display) must change the icons of the home screen as in the app drawer, and
// the icons and their labels must stay visible in portrait and landscape at every value.
Item {
    id: root
    width: 1440
    height: 1440

    // Replace the objects of the home screen that the desktop uses
    Item {
        id: statusbar
        height: 56
    }

    Component {
        id: appComponent
        QtObject {
            property string title
            property string filePath
            property string iconId: "icon-launcher-default"
            property bool isLaunching: false
        }
    }

    // Apps of the launcher, found by their desktop file
    ListModel {
        id: launcherApps
        property var apps: []
        property int itemCount: apps.length
        function get(index) { return apps[index] }
        property var allItems: launcherApps
    }

    ListModel {
        id: layoutModel

        function moveItem(role, value, gridX, gridY, page) {
            for (let i = 0; i < count; i++) {
                if (get(i)[role] === value) {
                    setProperty(i, "gridX", gridX)
                    setProperty(i, "gridY", gridY)
                    setProperty(i, "page", page)
                }
            }
        }

        function moveDesktopApp(desktopFile, gridX, gridY, page) {
            moveItem("desktopFile", desktopFile, gridX, gridY, page)
        }

        function moveDesktopFolder(folderId, gridX, gridY, page) {
            moveItem("folderId", folderId, gridX, gridY, page)
        }

        function addDesktopApp(desktopFile, gridX, gridY, page) {
            append({ "location": "desktop", "page": page, "itemType": "app", "gridX": gridX, "gridY": gridY,
                     "desktopFile": desktopFile, "widthCells": 1, "heightCells": 1 })
        }
    }

    Component {
        id: desktopComponent
        HomeDesktop {
            launcherModel: launcherApps
            homescreenModel: layoutModel
        }
    }

    TestCase {
        name: "HomeScaling"
        when: windowShown

        // Apps in the corners of the 4 x 6 grid and a folder
        function init() {
            const apps = []
            const cells = [[0, 0], [3, 0], [0, 5], [3, 5], [1, 2]]
            for (let i = 0; i < cells.length; i++) {
                const name = i % 2 ? "App " + i : "Application with a long name " + i
                apps.push(createTemporaryObject(appComponent, root,
                                                { "title": name, "filePath": "/apps/" + i + ".desktop" }))
                layoutModel.append({ "location": "desktop", "page": 0, "itemType": "app", "gridX": cells[i][0],
                                     "gridY": cells[i][1], "desktopFile": i + ".desktop", "widthCells": 1,
                                     "heightCells": 1 })
            }
            layoutModel.append({ "location": "desktop", "page": 0, "itemType": "folder", "gridX": 2, "gridY": 3,
                                 "folderId": "f1", "folderName": "Games", "folderApps": ["1.desktop"],
                                 "widthCells": 1, "heightCells": 1 })
            launcherApps.apps = apps
        }

        function cleanup() {
            layoutModel.clear()
            launcherApps.apps = []
        }

        function findAll(item, test, found) {
            for (let i = 0; i < item.children.length; i++) {
                const child = item.children[i]
                if (test(child)) {
                    found.push(child)
                }
                findAll(child, test, found)
            }
            return found
        }

        // The app and folder icons with a label: [icon, label, cell]
        function shownIcons(desktop) {
            const labels = findAll(desktop, (child) => child.maximumLineCount === 2 && child.visible
                                                     && child.text.length > 0, [])
            const result = []
            for (const label of labels) {
                // The first child of the icon item is the icon (Image or the folder background)
                const icon = label.parent.children[0]
                // The icon item fills the cell delegate (through the item that scales while dragging)
                const cell = label.parent.parent.parent
                result.push({ "icon": icon, "label": label, "cell": cell })
            }
            return result
        }

        function createDesktop(width, height, factor) {
            // The dock as in AppDock, which is as wide as the shorter screen side
            const dockHeight = Math.min(width, height) / 4 * 0.58 * factor + Theme.itemSpacingLarge * 3
            const desktop = createTemporaryObject(desktopComponent, root,
                                                  { "width": width, "height": height, "sizeFactor": factor,
                                                    "dockTopY": height - dockHeight })
            tryVerify(() => shownIcons(desktop).length === layoutModel.count, 5000, "all icons with labels")
            // The icons move into their cells with an animation
            wait(300)
            return desktop
        }

        function rect(item, desktop) {
            const p = item.mapToItem(desktop, 0, 0)
            return { "x": p.x, "y": p.y, "right": p.x + item.width, "bottom": p.y + item.height }
        }

        function test_sizes_data() {
            const rows = []
            for (const screen of [[720, 1440, "portrait"], [1440, 720, "landscape"], [1280, 800, "vm"]]) {
                for (const factor of [0.7, 1, 1.5, 2]) {
                    rows.push({ "tag": screen[2] + " " + factor, "width": screen[0], "height": screen[1],
                                "factor": factor })
                }
            }
            return rows
        }

        function test_sizes(data) {
            const desktop = createDesktop(data.width, data.height, data.factor)
            // The size of an icon in the app drawer at this factor
            const drawerIcon = Math.min(data.width, data.height) / 4 * 0.58 * data.factor
            for (const shown of shownIcons(desktop)) {
                const name = shown.label.text
                const icon = rect(shown.icon, desktop)
                const label = rect(shown.label, desktop)
                const cell = rect(shown.cell, desktop)
                // Never bigger than in the drawer; as in the drawer, or it fills much of a low cell
                verify(shown.icon.width <= drawerIcon + 0.5, name + ": icon " + shown.icon.width + ", drawer "
                       + drawerIcon)
                // A low cell (landscape) has the label beside the icon: the icon takes most of the cell height
                const lowCell = shown.cell.width > shown.cell.height * 2
                verify(shown.icon.width >= Math.min(drawerIcon, shown.cell.height * (lowCell ? 0.75 : 0.6)),
                       name + ": icon " + shown.icon.width + " in a cell " + shown.cell.height + " high")
                // Icon and label stay in the cell
                for (const part of [[icon, "icon"], [label, "label"]]) {
                    verify(part[0].x >= cell.x - 0.5 && part[0].right <= cell.right + 0.5
                           && part[0].y >= cell.y - 0.5 && part[0].bottom <= cell.bottom + 0.5,
                           name + ": " + part[1] + " " + JSON.stringify(part[0]) + " out of " + JSON.stringify(cell))
                }
                // The label does not cover the icon and shows at least one line in the font of the theme
                verify(label.y >= icon.bottom - 0.5 || label.x >= icon.right - 0.5,
                       name + ": label " + JSON.stringify(label) + " on the icon " + JSON.stringify(icon))
                compare(shown.label.font.pixelSize, Theme.fontSizeLarge)
                verify(shown.label.height >= shown.label.font.pixelSize, name + ": label " + shown.label.height
                       + " high")
                verify(shown.label.width >= shown.label.font.pixelSize * 3, name + ": label " + shown.label.width
                       + " wide")
            }
        }

        function test_biggerFactorBiggerIcons() {
            let lastIcon = 0
            for (const factor of [0.5, 0.6, 0.7, 0.8, 0.9, 1]) {
                const desktop = createDesktop(720, 1440, factor)
                const icon = shownIcons(desktop)[0].icon.width
                verify(icon > lastIcon, "factor " + factor + ": icon " + icon + " after " + lastIcon)
                lastIcon = icon
            }
        }

        // Bigger scalings give fewer columns, as in the app drawer; a wide screen gets more columns
        function test_columns_data() {
            return [
                { "tag": "portrait 0.7", "width": 720, "height": 1440, "factor": 0.7, "columns": 5 },
                { "tag": "portrait 1", "width": 720, "height": 1440, "factor": 1, "columns": 4 },
                { "tag": "portrait 1.5", "width": 720, "height": 1440, "factor": 1.5, "columns": 2 },
                { "tag": "portrait 2", "width": 720, "height": 1440, "factor": 2, "columns": 2 },
                { "tag": "vm 1", "width": 1280, "height": 800, "factor": 1, "columns": 6 },
                { "tag": "vm 1.4", "width": 1280, "height": 800, "factor": 1.4, "columns": 4 },
                { "tag": "vm 2", "width": 1280, "height": 800, "factor": 2, "columns": 3 }
            ]
        }

        function test_columns(data) {
            const desktop = createDesktop(data.width, data.height, data.factor)
            compare(desktop.columns, data.columns)
        }

        // Every icon has a cell of its own in the grid, at every scaling
        function test_noOverlap(data) {
            const desktop = createDesktop(data.width, data.height, data.factor)
            const shown = shownIcons(desktop)
            const cells = []
            for (const icon of shown) {
                const cell = rect(icon.cell, desktop)
                verify(cell.x >= -0.5 && cell.y >= -0.5 && cell.right <= desktop.width + 0.5
                       && cell.bottom <= desktop.dockTopY + 0.5, icon.label.text + ": cell " + JSON.stringify(cell))
                for (const other of cells) {
                    verify(cell.right <= other.x + 0.5 || other.right <= cell.x + 0.5
                           || cell.bottom <= other.y + 0.5 || other.bottom <= cell.y + 0.5,
                           icon.label.text + ": cell " + JSON.stringify(cell) + " on " + JSON.stringify(other))
                }
                cells.push(cell)
            }
        }

        function test_noOverlap_data() {
            return test_sizes_data()
        }

        function storedCells() {
            const cells = []
            for (let i = 0; i < layoutModel.count; i++) {
                cells.push(layoutModel.get(i).gridX + "," + layoutModel.get(i).gridY)
            }
            return cells
        }

        // Another scaling or a rotation only changes how the icons are shown, not the stored cells, so the
        // scaling 1 in portrait shows each icon in its stored cell again
        function test_storedCellsKept() {
            const stored = storedCells()
            for (const screen of [[720, 1440, 2], [1280, 800, 1.4], [1280, 800, 0.7]]) {
                createDesktop(screen[0], screen[1], screen[2])
                compare(storedCells(), stored)
            }
            const desktop = createDesktop(720, 1440, 1)
            for (const item of findAll(desktop, (child) => child.storedCell !== undefined && child.shown, [])) {
                compare(item.cell, item.storedCell)
            }
        }

        // An icon moved at a big scaling: the stored cells are the shown ones, and no two icons share a cell
        function test_dropStoresShownCells() {
            // Without the folder, the 2 x 3 grid has a free cell
            layoutModel.remove(layoutModel.count - 1)
            const desktop = createDesktop(720, 1440, 2)
            const items = findAll(desktop, (child) => child.storedCell !== undefined && child.shown, [])
            items.sort((a, b) => a.cell - b.cell)
            // The grid is smaller than the stored cells: some icons show in other cells
            verify(items.some((item) => item.cell !== item.storedCell))
            // Move the first icon to the free cell before the others
            const free = items[1].cell - 1
            verify(free > items[0].cell, "a free cell before " + items[1].key)
            const start = items[0].mapToItem(root, items[0].width / 2, items[0].height / 2)
            const end = desktop.mapToItem(root, (free % desktop.columns + 0.5) * items[0].width,
                                          (Math.floor(free / desktop.columns) + 0.5) * items[0].height)
            mousePress(root, start.x, start.y)
            wait(1000)
            for (let step = 1; step <= 10; step++) {
                mouseMove(root, start.x + (end.x - start.x) * step / 10, start.y + (end.y - start.y) * step / 10)
            }
            mouseRelease(root, end.x, end.y)
            tryVerify(() => items.every((item) => item.cell === item.storedCell), 1000, "stored as shown")
            compare(items[0].cell, free)
            const stored = storedCells()
            compare(new Set(stored).size, stored.length, "cells " + stored)
        }

        // The shown icons by their key, with their shown cells
        function shownItems(desktop) {
            return findAll(desktop, (child) => child.storedCell !== undefined && child.shown, [])
        }

        function shownCellsByKey(desktop) {
            const cells = {}
            for (const item of shownItems(desktop)) {
                cells[item.key] = item.cell
            }
            return cells
        }

        // A new app: the other icons stay where they are seen, it is stored as shown, and no two icons share a cell
        function verifyNewApp(desktop, before, cell) {
            tryVerify(() => shownItems(desktop).some((item) => item.key === "new.desktop"), 1000, "new app shown")
            const items = shownItems(desktop)
            tryVerify(() => items.every((item) => item.cell === item.storedCell), 1000, "stored as shown")
            const after = shownCellsByKey(desktop)
            compare(after["new.desktop"], cell, "cell of the new app")
            for (const key in before) {
                compare(after[key], before[key], key + " kept its cell")
            }
            const stored = storedCells()
            compare(new Set(stored).size, stored.length, "cells " + stored)
        }

        // "Add to home screen" at the scaling 1.4 in landscape (more columns than stored) and 2 in portrait (fewer):
        // the first free cell of the grid that is shown, not of the stored 4 x 6 grid
        function test_addToHomeScreen_data() {
            return [
                { "tag": "vm 1.4", "width": 1280, "height": 800, "factor": 1.4 },
                { "tag": "vm 2", "width": 1280, "height": 800, "factor": 2 },
                { "tag": "portrait 2", "width": 720, "height": 1440, "factor": 2 }
            ]
        }

        function test_addToHomeScreen(data) {
            const desktop = createDesktop(data.width, data.height, data.factor)
            const before = shownCellsByKey(desktop)
            const used = Object.values(before)
            let free = 0
            while (used.indexOf(free) !== -1) {
                free++
            }
            desktop.addApp("new.desktop")
            verifyNewApp(desktop, before, free)
        }

        // A drop from the dock: the shown cell under the point, or the next free one when that cell has an icon
        function test_dropFromDock_data() {
            return [
                { "tag": "vm 1.4 free", "width": 1280, "height": 800, "factor": 1.4, "occupied": false },
                { "tag": "vm 2 free", "width": 1280, "height": 800, "factor": 2, "occupied": false },
                { "tag": "vm 2 on an icon", "width": 1280, "height": 800, "factor": 2, "occupied": true },
                { "tag": "portrait 2 free", "width": 720, "height": 1440, "factor": 2, "occupied": false }
            ]
        }

        function test_dropFromDock(data) {
            // Without the folder, also the small grids have a free cell
            layoutModel.remove(layoutModel.count - 1)
            const desktop = createDesktop(data.width, data.height, data.factor)
            const before = shownCellsByKey(desktop)
            const used = Object.values(before)
            // The last free cell of the shown grid, or the cell of the last icon
            let target = desktop.columns * desktop.rows - 1
            while (used.indexOf(target) !== -1 !== data.occupied) {
                target--
            }
            verify(target >= 0, "a target cell")
            let expected = target
            while (used.indexOf(expected) !== -1) {
                expected++
            }
            const item = shownItems(desktop)[0]
            const x = item.parent.x + (target % desktop.columns + 0.5) * item.width
            const y = item.parent.y + (Math.floor(target / desktop.columns) + 0.5) * item.height
            desktop.addAppAt("new.desktop", x, y)
            verifyNewApp(desktop, before, expected)
            // The new icon is under the point, unless that cell had an icon
            const added = shownItems(desktop).find((child) => child.key === "new.desktop")
            const p = added.mapToItem(desktop, 0, 0)
            compare(x >= p.x && x <= p.x + added.width && y >= p.y && y <= p.y + added.height, !data.occupied,
                    "under the point")
        }
    }
}
