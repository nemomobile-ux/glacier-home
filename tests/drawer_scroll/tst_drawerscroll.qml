import QtQuick
import QtTest
import org.nemomobile.lipstick
import "../../src/qml"

// More apps than fit on the screen: the drawer must scroll to the last one. A vertical swipe over the open drawer
// closes it only when the swipe cannot scroll the apps.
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
        name: "DrawerScroll"
        when: windowShown

        function createLauncher(count) {
            const launcher = createTemporaryObject(launcherComponent, root)
            for (let i = 0; i < count; i++) {
                const app = createTemporaryObject(appComponent, root,
                                                  { "title": "App " + i, "filePath": "/apps/app" + i + ".desktop" })
                launcher.launcherFolderModel.append({ "object": app })
            }
            const view = findItem(launcher, (child) => child.cellHeight !== undefined
                                                       && child.folderIndex !== undefined)
            tryVerify(() => view.count === count && view.contentHeight > view.height)
            return { "launcher": launcher, "view": view }
        }

        // A swipe that starts with the apps at the top: down closes the drawer, up scrolls the apps
        function test_swipeAtTop() {
            const shown = createLauncher(60)
            const launcher = shown.launcher
            verify(shown.view.atYBeginning)
            launcher.swipeStarted()
            verify(launcher.swipeClosesDrawer(true))
            verify(!launcher.swipeClosesDrawer(false))
        }

        function test_swipeInTheMiddle() {
            const shown = createLauncher(60)
            const view = shown.view
            const launcher = shown.launcher
            view.contentY = (view.contentHeight - view.height) / 2
            launcher.swipeStarted()
            verify(!launcher.swipeClosesDrawer(true))
            verify(!launcher.swipeClosesDrawer(false))
        }

        function test_swipeAtTheEnd() {
            const shown = createLauncher(60)
            const view = shown.view
            const launcher = shown.launcher
            view.positionViewAtEnd()
            tryVerify(() => view.atYEnd)
            launcher.swipeStarted()
            verify(!launcher.swipeClosesDrawer(true))
            verify(launcher.swipeClosesDrawer(false))
        }

        // Few apps: the grid cannot scroll, every vertical swipe closes the drawer
        function test_swipeWithFewApps() {
            const launcher = createTemporaryObject(launcherComponent, root)
            const app = createTemporaryObject(appComponent, root, { "title": "A", "filePath": "/apps/a.desktop" })
            launcher.launcherFolderModel.append({ "object": app })
            launcher.swipeStarted()
            verify(launcher.swipeClosesDrawer(true))
            verify(launcher.swipeClosesDrawer(false))
        }

        function test_swipesReachTheLastApp() {
            const view = createLauncher(60).view
            verify(view.interactive)
            for (let i = 0; i < 20 && !view.atYEnd; i++) {
                mouseDrag(view, view.width / 2, view.height * 0.8, 0, -view.height * 0.5, Qt.LeftButton, Qt.NoModifier,
                          10)
                tryVerify(() => !view.moving, 5000)
            }
            verify(view.atYEnd, "contentY " + view.contentY + " of " + view.contentHeight + ", height " + view.height)
            // The last app is inside the visible part of the grid
            const last = view.itemAtIndex(59)
            verify(last)
            const pos = last.mapToItem(view, 0, 0)
            verify(pos.y >= 0 && pos.y + view.cellHeight <= view.height + 1, "last app at " + pos.y)
        }

        function test_flickMovesFast() {
            const view = createLauncher(60).view
            flick(view, view.width / 2, view.height * 0.8, 0, -view.height * 0.4)
            // A fast swipe goes on after the finger lifts
            tryVerify(() => view.contentY > view.height * 0.4 + 10, 2000, "contentY " + view.contentY)
        }

        function flick(item, x, y, dx, dy) {
            mousePress(item, x, y)
            for (let step = 1; step <= 5; step++) {
                mouseMove(item, x + dx * step / 5, y + dy * step / 5, 10)
            }
            mouseRelease(item, x + dx, y + dy)
        }
    }
}
