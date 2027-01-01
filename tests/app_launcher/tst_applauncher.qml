import QtQuick
import QtTest
import Nemo.Configuration
import org.nemomobile.lipstick
import "../../src/qml"

Item {
    id: root
    width: 720
    height: 1440

    // Replace the objects of the home screen that the launcher uses
    Item {
        id: desktop
        width: root.width
        height: root.height
        // Above the launcher, as on the home screen: the menu and the pages of the launcher go here
        z: 1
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
            property bool isSandboxed: false
            property bool sandboxingDisabled: false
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
        name: "AppLauncher"
        when: windowShown

        function app(title) {
            return createTemporaryObject(appComponent, root, { "title": title, "filePath": "/apps/" + title + ".desktop" })
        }

        // A launcher with an app and a folder of two apps, as glacier-home 1.x left them in applications.menu
        function createLauncher() {
            const launcher = createTemporaryObject(launcherComponent, root)
            const folder = createTemporaryObject(folderComponent, root, { "title": "Games" })
            for (const title of ["Chess", "Mines"]) {
                const folderApp = app(title)
                folder.append({ "object": folderApp, "iconId": folderApp.iconId })
            }
            launcher.launcherFolderModel.append({ "object": app("Clock") })
            launcher.launcherFolderModel.append({ "object": folder })
            return { "launcher": launcher, "folder": folder }
        }

        function findFolderIcon(launcher) {
            return findItem(launcher, (child) => child.folderAppsCount !== undefined)
        }

        function test_folderIsShown() {
            const shown = createLauncher()
            tryVerify(() => findFolderIcon(shown.launcher) !== null)
            const icon = findFolderIcon(shown.launcher)
            compare(icon.iconCaption.text, "Games")
            compare(icon.folderAppsCount, 2)
            verify(icon.width > 0 && icon.height > 0)
        }

        function test_tapOpensFolder() {
            const shown = createLauncher()
            tryVerify(() => findFolderIcon(shown.launcher) !== null)
            // The touch area of an icon is moved into the content of the grid
            const touchArea = findItem(shown.launcher, (child) => child.slideMoveAnim !== undefined && child.isFolder)
            verify(touchArea)
            tryVerify(() => !touchArea.slideMoveAnim.running && touchArea.width > 0)
            mouseClick(touchArea)
            const folderView = findItem(desktop, (child) => child.reorderItem !== undefined && child.count !== undefined
                                                         && child.parent === desktop)
            verify(folderView)
            compare(folderView.model, shown.folder)
            tryCompare(folderView, "count", 2)
        }

        function sailhn() {
            return createTemporaryObject(appComponent, root, { "title": "SailHN", "isSandboxed": true,
                                                               "filePath": "/apps/harbour-sailhn.desktop" })
        }

        function menuButton(text) {
            return findItem(desktop, (child) => child.text === text && child.clicked !== undefined)
        }

        // The long press menu offers the sailjail permissions only for an app that sailjail starts in a sandbox
        function test_permissionsOnlyForSandboxedApps() {
            const launcher = createTemporaryObject(launcherComponent, root)
            const plain = app("Foot")
            launcher.contextMenuItem = plain
            verify(menuButton("Uninstall").visible)
            verify(!menuButton("App permissions").visible)
            launcher.contextMenuItem = null
            const sandboxed = sailhn()
            launcher.contextMenuItem = sandboxed
            verify(menuButton("App permissions").visible)
        }

        // lipstick starts an app the user took out of the sandbox directly; its menu still leads to the switch
        function test_permissionsForUnsandboxedApp() {
            const launcher = createTemporaryObject(launcherComponent, root)
            const unsandboxed = app("Foot")
            unsandboxed.sandboxingDisabled = true
            launcher.contextMenuItem = unsandboxed
            verify(menuButton("App permissions").visible)
        }

        function test_permissionsOpensPage() {
            const launcher = createTemporaryObject(launcherComponent, root)
            const sandboxed = sailhn()
            launcher.contextMenuItem = sandboxed
            // The Column of the menu places the buttons when the window draws
            waitForRendering(desktop)
            mouseClick(menuButton("App permissions"))
            compare(launcher.contextMenuItem, null)
            const page = findItem(desktop, (child) => child.permissions !== undefined)
            verify(page)
            verify(page.visible)
            compare(page.permissions.application, "harbour-sailhn")
            waitForRendering(desktop)
            mouseClick(findItem(page, (child) => child.text === "Close"))
            tryVerify(() => findItem(desktop, (child) => child.permissions !== undefined) === null)
        }

        // A fling of the app grid is limited to four heights of its page per second
        function test_maximumFlickVelocity() {
            const launcher = createTemporaryObject(launcherComponent, root)
            const grid = findItem(launcher, (child) => child.onUninstall !== undefined)
            verify(grid)
            compare(grid.maximumFlickVelocity, grid.parent.height * 4)
        }
    }
}
