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
            const desktop = createTemporaryObject(desktopComponent, root,
                                                  { "width": width, "height": height, "sizeFactor": factor })
            tryVerify(() => shownIcons(desktop).length === 6, 5000, "6 icons with labels")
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
                compare(shown.label.font.pixelSize, Theme.fontSizeSmall)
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
    }
}
