import QtQuick
import QtTest
import Nemo
import org.nemomobile.lipstick
import "../../src/qml"

// The scaling of glacier-settings (Display) must change the icons of the app drawer, not only the fonts, and the
// drawer must stay usable at every value of the slider (0.5 to 2): icons and labels fit their cells.
Item {
    id: root
    width: 720
    height: 1440

    // Replace the objects of the home screen that the launcher uses
    Item {
        id: desktop
        width: root.width
        height: root.height
    }

    Item {
        id: statusbar
        height: 50
    }

    QtObject {
        id: fileUtils
        function getBlacklistedApplications() { return [] }
    }

    QtObject {
        id: pkgUtils
        signal packageManagerTransactionStarted()
        signal packageManagerActionProgress(string action, string status, int progress)
        signal packageManagerTransactionFinished()
    }

    Item {
        id: lockScreen
    }

    Component {
        id: launcherComponent
        AppLauncher {}
    }

    Component {
        id: appComponent
        QtObject {
            property int type: LauncherModel.Application
            property string title
            property string iconId: "icon-launcher-default"
            property string filePath
            property bool isLaunching: false
        }
    }

    Component {
        id: folderComponent
        LauncherFolderItem {}
    }

    function findItem(item, test) {
        for (let i = 0; i < item.children.length; i++) {
            const child = item.children[i]
            if (test(child)) {
                return child
            }
            const found = findItem(child, test)
            if (found) {
                return found
            }
        }
        return null
    }

    TestCase {
        name: "DrawerScaling"
        when: windowShown

        function app(title) {
            return createTemporaryObject(appComponent, root,
                                         { "title": title, "filePath": "/apps/" + title + ".desktop" })
        }

        function createLauncher(width, height, factor) {
            desktop.width = width
            desktop.height = height
            const launcher = createTemporaryObject(launcherComponent, root,
                                                   { "width": width, "height": height, "sizeFactor": factor })
            // Long titles: the label must stay inside its cell
            for (let i = 0; i < 12; i++) {
                launcher.launcherFolderModel.append({ "object": app("Application with a long name " + i) })
            }
            const folder = createTemporaryObject(folderComponent, root, { "title": "Games" })
            const folderApp = app("Chess")
            folder.append({ "object": folderApp, "iconId": folderApp.iconId })
            launcher.launcherFolderModel.append({ "object": folder })
            return { "launcher": launcher, "folder": folder }
        }

        function grid(launcher) {
            return findItem(launcher, (child) => child.gridColumns !== undefined)
        }

        // The first app: its touch area moves into the content of the grid with the icon and the label
        function appIcon(view) {
            const isApp = (child) => child.slideMoveAnim !== undefined && child.isFolder === false
            // The grid makes its delegates at the next polish
            tryVerify(() => findItem(view.contentItem, isApp) !== null, 5000, "app touch area")
            const touchArea = findItem(view.contentItem, isApp)
            const image = findItem(touchArea, (child) => child.asynchronous === true && child.source !== undefined)
            verify(image, "icon image")
            const label = findItem(touchArea, (child) => child.elide !== undefined)
            verify(label, "label")
            // The parent of the image is as big as the icon
            return { "icon": image.parent, "label": label }
        }

        function test_followsTheSetting() {
            // Without an explicit value the launcher follows Theme, which reads the dconf key of the slider
            const launcher = createTemporaryObject(launcherComponent, root, { "width": 720, "height": 1440 })
            compare(launcher.sizeFactor, Theme.dpScaleFactor)
        }

        function test_sizes_data() {
            const rows = []
            for (const screen of [[720, 1440, "portrait"], [1440, 720, "landscape"], [1280, 800, "vm"]]) {
                for (const factor of [0.5, 0.7, 1, 1.5, 2]) {
                    rows.push({ "tag": screen[2] + " " + factor, "width": screen[0], "height": screen[1],
                                "factor": factor })
                }
            }
            return rows
        }

        function test_sizes(data) {
            const shown = createLauncher(data.width, data.height, data.factor)
            const view = grid(shown.launcher)
            tryVerify(() => view.count === 13 && view.cellWidth > 0)
            const item = appIcon(view)
            const shortSide = Math.min(data.width, data.height)

            // The icon follows the factor: a quarter of the short side times 0.58 at the factor 1
            fuzzyCompare(item.icon.width, shortSide / 4 * 0.58 * data.factor, 1)
            // Icon and label fit across the cell, with a gap to the next icon
            verify(item.icon.width <= view.cellWidth * 0.75, item.icon.width + " in a cell of " + view.cellWidth)
            compare(item.label.width, view.cellWidth - Theme.itemSpacingSmall)
            // Icon, gap and two lines of the label fit in the height of the cell
            compare(item.label.font.pixelSize, Theme.fontSizeLarge)
            // A long name gets two lines before it is cut
            verify(!item.label.truncated || item.label.lineCount === 2, item.label.text + ": "
                   + item.label.lineCount + " line in a label " + item.label.height + " high")
            verify(item.icon.height + Theme.itemSpacingSmall + item.label.height <= view.cellHeight,
                   "content " + (item.icon.height + Theme.itemSpacingSmall + item.label.height)
                   + " in a cell of " + view.cellHeight)
            // A sensible number of columns: 4 in portrait at the factor 1 as before, at least 2, the cells fill the row
            verify(view.gridColumns >= 2 && view.gridColumns <= 16, view.gridColumns + " columns")
            if (data.width < data.height) {
                compare(view.gridColumns, Math.floor(4 / data.factor + 0.001))
            }
            fuzzyCompare(view.gridColumns * view.cellWidth, view.width, 1)
            // The search field below the grid does not cover the labels of its last visible row
            const search = findItem(shown.launcher, (child) => child.searchActive !== undefined)
            const gridBottom = view.mapToItem(shown.launcher, 0, view.height).y
            const searchTop = search.mapToItem(shown.launcher, 0, 0).y
            verify(gridBottom <= searchTop + 1, "grid ends at " + gridBottom + ", search starts at " + searchTop)

            // An open folder shows its apps as big as the drawer
            const folderView = findItem(desktop, (child) => child.reorderItem !== undefined && child.count !== undefined
                                                         && child.parent === desktop)
            folderView.model = shown.folder
            tryCompare(folderView, "count", 1)
            const folderGrid = findItem(folderView, (child) => child.cellHeight !== undefined && child.count === 1)
            compare(folderGrid.cellHeight, view.cellHeight)
            const folderItem = appIcon(folderGrid)
            fuzzyCompare(folderItem.icon.width, item.icon.width, 0.01)
            verify(folderItem.icon.width < folderGrid.cellWidth, "folder: icon " + folderItem.icon.width
                   + " in a cell " + folderGrid.cellWidth + " wide")
            folderView.model = 0
        }

        function test_biggerFactorBiggerIcons() {
            let lastIcon = 0
            let lastColumns = 100
            for (const factor of [0.5, 0.6, 0.7, 0.8, 0.9, 1, 1.2, 1.5, 1.8, 2]) {
                const shown = createLauncher(720, 1440, factor)
                const view = grid(shown.launcher)
                tryVerify(() => view.count === 13 && view.cellWidth > 0)
                const icon = appIcon(view).icon.width
                verify(icon > lastIcon, "factor " + factor + ": icon " + icon + " after " + lastIcon)
                verify(view.gridColumns <= lastColumns, "factor " + factor + ": " + view.gridColumns + " columns")
                lastIcon = icon
                lastColumns = view.gridColumns
            }
        }
    }
}
