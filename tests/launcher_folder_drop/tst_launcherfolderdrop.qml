import QtQuick
import QtTest
import org.nemomobile.lipstick
import org.nemomobile.glacier
import "../../src/qml"

// The launcher grid (the app drawer, and the home page with infinite scrolling): an app held and dropped on another
// app makes a folder of the two; dropped on a folder it goes into the folder. The system swipes are off meanwhile.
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

    // A held icon stops the pages from moving
    Item {
        id: pager
        property QtObject item: QtObject {
            property bool interactive: true
        }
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
        AppLauncher {
            width: root.width
            height: root.height
        }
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
        name: "LauncherFolderDrop"
        when: windowShown

        function app(title) {
            return createTemporaryObject(appComponent, root,
                                         { "title": title, "filePath": "/apps/" + title + ".desktop" })
        }

        // Clock, Notes and a folder Games in the first row of the grid
        function createLauncher() {
            const launcher = createTemporaryObject(launcherComponent, root)
            const model = launcher.launcherFolderModel
            model.calls = []
            model.append({ "object": app("Clock"), "type": LauncherModel.Application })
            model.append({ "object": app("Notes"), "type": LauncherModel.Application })
            const folder = createTemporaryObject(folderComponent, root, { "title": "Games" })
            const chess = app("Chess")
            folder.append({ "object": chess, "iconId": chess.iconId })
            model.append({ "object": folder, "type": LauncherModel.Folder })
            const view = findItem(launcher, (child) => child.cellHeight !== undefined && child.folderIndex !== undefined)
            tryVerify(() => view.count === 3 && touchArea(view, "Clock") !== null && touchArea(view, "Games") !== null)
            return { "launcher": launcher, "view": view }
        }

        // The touch areas of the icons move into the content of the grid; one row, sorted by x as in the model
        function touchArea(view, title) {
            const titles = ["Clock", "Notes", "Games"]
            const areas = view.contentItem.children.filter((child) => child.slideMoveAnim !== undefined)
            if (areas.length !== titles.length || areas.some((area) => area.slideMoveAnim.running)) {
                return null
            }
            areas.sort((a, b) => a.x - b.x)
            // Until the grid has its width, all icons sit in the first cell
            for (let i = 0; i < areas.length; i++) {
                if (Math.abs(areas[i].x - i * view.cellWidth) > 2) {
                    return null
                }
            }
            return areas[titles.indexOf(title)]
        }

        // Hold the icon, then drag its center onto the center of the target and let go
        function drop(view, title, targetTitle) {
            const source = touchArea(view, title)
            const target = touchArea(view, targetTitle)
            const from = source.mapToItem(root, source.width / 2, source.height / 2)
            const to = target.mapToItem(root, target.width / 2, target.height / 2)
            mousePress(root, from.x, from.y)
            tryVerify(() => source.reordering, 3000, "the held icon is lifted")
            // A long vertical drag must not be taken as a system swipe (it opened or closed the app drawer)
            verify(!SwipeDetector.enabled)
            for (let step = 1; step <= 10; step++) {
                mouseMove(root, from.x + (to.x - from.x) * step / 10, from.y + (to.y - from.y) * step / 10, 20)
            }
            // The grid marks the icon under the held one as the folder target
            tryVerify(() => view.folderIndex >= 0, 2000, "folder target")
            mouseRelease(root, to.x, to.y)
        }

        function test_appOnAppMakesFolder() {
            const shown = createLauncher()
            drop(shown.view, "Clock", "Notes")
            compare(shown.launcher.launcherFolderModel.calls, ["createFolder 1", "moveToFolder Clock folder"])
            verify(pager.item.interactive)
            verify(SwipeDetector.enabled)
        }

        function test_appOnFolderGoesIn() {
            const shown = createLauncher()
            drop(shown.view, "Clock", "Games")
            compare(shown.launcher.launcherFolderModel.calls, ["moveToFolder Clock Games"])
            verify(SwipeDetector.enabled)
        }
    }
}
