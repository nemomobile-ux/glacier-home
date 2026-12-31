import QtQuick
import QtTest
import org.nemomobile.lipstick
import org.nemomobile.glacier
import "../../src/qml"
import "../../src/qml/mainscreen"

// One folder view for all folders: the folder popup of the new home screen shows the folders of the home screen and
// of the launcher (the app drawer, and the home page with infinite scrolling).
Item {
    id: root
    width: 720
    height: 1440

    // Replace the objects of the home screen that the launcher and the desktop use. The folder view lies in desktop,
    // over the launcher and the home screen.
    Item {
        id: desktop
        width: root.width
        height: root.height
        z: 1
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
        id: appComponent
        QtObject {
            property int type: LauncherModel.Application
            property string title
            property string iconId: "icon-launcher-default"
            property string filePath
            property bool isLaunching: false
        }
    }

    property var apps: [appComponent.createObject(root, { "title": "Clock", "filePath": "/apps/clock.desktop" }),
                        appComponent.createObject(root, { "title": "Notes", "filePath": "/apps/notes.desktop" }),
                        appComponent.createObject(root, { "title": "Chess", "filePath": "/apps/chess.desktop" })]

    // All apps of the launcher, as LauncherModel.allItems
    ListModel {
        id: allApps
        property int itemCount: count
        Component.onCompleted: {
            for (const app of root.apps) {
                append({ "object": app })
            }
        }
    }

    // The home screen layout
    ListModel {
        id: layoutModel
        property var calls: []

        function renameDesktopFolder(folderId, name) {
            calls.push("rename " + folderId + " " + name)
        }

        function setDesktopFolderColor(folderId, color) {
            calls.push("color " + folderId + " " + color)
        }

        function removeAppFromDesktopFolder(folderId, desktopFile) {
            calls.push("remove " + folderId + " " + desktopFile)
        }

        function setDesktopFolderOrder(folderId, desktopFiles) {
            calls.push("order " + folderId + " " + desktopFiles.join(","))
        }
    }

    Component {
        id: launcherComponent
        AppLauncher {
            width: root.width
            height: root.height
        }
    }

    Component {
        id: desktopComponent
        HomeDesktop {
            width: root.width
            height: root.height
            homescreenModel: layoutModel
            dockTopY: root.height - 150
        }
    }

    Component {
        id: folderComponent
        LauncherFolderItem {}
    }

    SignalSpy {
        id: movedOut
        signalName: "moveIconOutOfFolder"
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
        name: "HomeFolderView"
        when: windowShown

        function init() {
            layoutModel.calls = []
            SwipeDetector.enabled = true
        }

        function createHome() {
            const launcher = createTemporaryObject(launcherComponent, root)
            launcher.launcherFolderModel.allItems = allApps
            const home = createTemporaryObject(desktopComponent, root,
                                               { "launcher": launcher, "launcherModel": launcher.launcherFolderModel })
            movedOut.target = home
            movedOut.clear()
            return { "launcher": launcher, "home": home }
        }

        // The folder view of the launcher
        function folderView() {
            return findItem(desktop, (child) => child.reorderItem !== undefined && child.count !== undefined)
        }

        function appsGrid(view) {
            return findItem(view, (child) => child.cellHeight !== undefined && child.count === view.count)
        }

        function nameField(view) {
            return findItem(view, (child) => child.placeholderText !== undefined)
        }

        // As a tap on the folder icon (a stub ListModel cannot hold the list of apps of a folder)
        function openHomeFolder(home) {
            home.openFolder("f1", "Tools", "#34c759", ["clock.desktop", "notes.desktop", "chess.desktop"])
            let view = null
            tryVerify(() => {
                view = folderView()
                return view !== null
            }, 1000, "a folder view shows")
            tryCompare(view, "count", 3)
            tryCompare(view, "opacity", 1)
            return view
        }

        // As a tap on a folder icon in the launcher (LauncherItemFolder.qml)
        function openLauncherFolder(launcher, title, count) {
            const folder = createTemporaryObject(folderComponent, root, { "title": title })
            for (let i = 0; i < count; i++) {
                folder.append({ "object": apps[i % 3], "iconId": apps[i % 3].iconId })
            }
            launcher.openFolder(folder)
            const view = folderView()
            verify(view)
            tryCompare(view, "count", count)
            tryCompare(view, "opacity", 1)
            return { "folder": folder, "view": view }
        }

        // The folders of the home screen and of the launcher open in the same view
        function test_homeAndLauncherFoldersShareTheView() {
            const shown = createHome()
            const homeView = openHomeFolder(shown.home)
            compare(homeView.model.title, "Tools")
            compare(homeView.model.get(0).object, apps[0])
            compare(homeView.model.get(2).object, apps[2])
            verify(shown.home.folderOpen)
            shown.home.closeFolder()
            tryVerify(() => !shown.home.folderOpen, 1000, "the home folder is closed")

            const opened = openLauncherFolder(shown.launcher, "Games", 1)
            verify(opened.view === homeView, "the same view shows both kinds of folders")
        }

        function test_tapOutsideCloses() {
            const shown = createHome()
            const view = openHomeFolder(shown.home)
            mouseClick(view, view.width / 2, 10)
            tryVerify(() => !view.model, 1000, "the folder is closed")
            verify(!shown.home.folderOpen)
        }

        // The first row of the folder grid has free cells
        function test_tapOnFreeCellClosesHomeFolder() {
            const shown = createHome()
            const view = openHomeFolder(shown.home)
            const grid = appsGrid(view)
            verify(grid.columns > 3)
            mouseClick(grid, grid.cellWidth * (grid.columns - 0.5), grid.cellHeight / 2)
            tryVerify(() => !view.model, 1000, "the folder is closed")
        }

        function test_tapOnFreeCellClosesLauncherFolder() {
            const shown = createHome()
            const opened = openLauncherFolder(shown.launcher, "Games", 1)
            const grid = appsGrid(opened.view)
            mouseClick(grid, grid.cellWidth * (grid.columns - 0.5), grid.cellHeight / 2)
            tryVerify(() => !opened.view.model, 1000, "the folder is closed")
        }

        function test_renameHomeFolder() {
            const shown = createHome()
            const view = openHomeFolder(shown.home)
            const field = nameField(view)
            compare(field.text, "Tools")
            field.text = "Work"
            mouseClick(view, view.width / 2, 10)
            tryVerify(() => !view.model, 1000, "the folder is closed")
            compare(layoutModel.calls, ["rename f1 Work"])
        }

        function test_renameLauncherFolder() {
            const shown = createHome()
            const opened = openLauncherFolder(shown.launcher, "Games", 2)
            const field = nameField(opened.view)
            compare(field.text, "Games")
            field.text = "Fun"
            mouseClick(opened.view, opened.view.width / 2, 10)
            tryVerify(() => !opened.view.model, 1000, "the folder is closed")
            compare(opened.folder.title, "Fun")
        }

        // Only home screen folders have a color
        function test_colorOfHomeFolder() {
            const shown = createHome()
            const view = openHomeFolder(shown.home)
            const orange = findItem(view, (child) => child.color !== undefined && child.visible
                                                     && String(child.color) === "#ff9f0a")
            verify(orange)
            mouseClick(orange)
            compare(layoutModel.calls, ["color f1 #ff9f0a"])
            view.closeFolder()

            const opened = openLauncherFolder(shown.launcher, "Games", 2)
            verify(!findItem(opened.view, (child) => child.color !== undefined && child.visible
                                                     && String(child.color) === "#ff9f0a"))
        }

        // A held icon: the system swipes are off, so a drag down does not open the app drawer
        function test_swipesOffWhileIconHeld() {
            const shown = createHome()
            const view = openHomeFolder(shown.home)
            const grid = appsGrid(view)
            // Let the icons settle in their cells
            wait(300)
            mousePress(grid, grid.cellWidth / 2, grid.cellHeight / 3)
            wait(1000)
            verify(!SwipeDetector.enabled, "the swipes are off while the icon is held")
            mouseRelease(grid, grid.cellWidth / 2, grid.cellHeight / 3)
            verify(SwipeDetector.enabled)
            verify(view.model, "the folder stays open")
            compare(view.count, 3)
        }

        // An app dragged out of the folder leaves it and goes back on the home screen
        function test_dragOutOfHomeFolder() {
            const shown = createHome()
            const view = openHomeFolder(shown.home)
            const grid = appsGrid(view)
            wait(300)
            const from = grid.mapToItem(root, grid.cellWidth / 2, grid.cellHeight / 3)
            // Above the grid, over the folder name
            const to = grid.mapToItem(root, grid.cellWidth / 2, -grid.cellHeight)
            mousePress(root, from.x, from.y)
            wait(1000)
            for (let step = 1; step <= 10; step++) {
                mouseMove(root, from.x + (to.x - from.x) * step / 10, from.y + (to.y - from.y) * step / 10, 20)
            }
            mouseRelease(root, to.x, to.y)
            tryCompare(movedOut, "count", 1)
            compare(movedOut.signalArguments[0][0], "clock.desktop")
            compare(layoutModel.calls, ["remove f1 clock.desktop"])
            tryCompare(view, "count", 2)
        }

        // An app dragged out of a launcher folder goes into the launcher (the drawer, or the infinite home page)
        function test_dragOutOfLauncherFolder() {
            const shown = createHome()
            const opened = openLauncherFolder(shown.launcher, "Games", 2)
            opened.folder.parentFolder = shown.launcher.launcherFolderModel
            shown.launcher.launcherFolderModel.calls = []
            const grid = appsGrid(opened.view)
            wait(300)
            const from = grid.mapToItem(root, grid.cellWidth / 2, grid.cellHeight / 3)
            const to = grid.mapToItem(root, grid.cellWidth / 2, -grid.cellHeight)
            mousePress(root, from.x, from.y)
            wait(1000)
            for (let step = 1; step <= 10; step++) {
                mouseMove(root, from.x + (to.x - from.x) * step / 10, from.y + (to.y - from.y) * step / 10, 20)
            }
            mouseRelease(root, to.x, to.y)
            const calls = shown.launcher.launcherFolderModel.calls
            compare(calls.length, 1)
            verify(calls[0].startsWith("moveToFolder Clock "), calls[0])
        }

        // A tap outside closes a folder, so it has no close button
        function test_noCloseButton() {
            const shown = createHome()
            const view = openHomeFolder(shown.home)
            verify(!findItem(view, (child) => child.visible
                                              && String(child.source).indexOf("image://theme/times") === 0))
        }

        // A folder bigger than the screen still leaves free space outside it
        function test_tapOutsideFullFolderCloses() {
            const shown = createHome()
            const opened = openLauncherFolder(shown.launcher, "Many", 60)
            const grid = appsGrid(opened.view)
            const gridBottom = grid.mapToItem(opened.view, 0, grid.height).y
            const free = opened.view.height - gridBottom
            verify(free >= 40, "free space below the apps: " + free)
            mouseClick(opened.view, opened.view.width / 2, opened.view.height - 20)
            tryVerify(() => !opened.view.model, 1000, "the folder is closed")
        }

        // An app dragged behind another one inside a home screen folder keeps its new place
        function test_dragReorderIsSaved() {
            const shown = createHome()
            const view = openHomeFolder(shown.home)
            const grid = appsGrid(view)
            wait(300)
            const from = grid.mapToItem(root, grid.cellWidth / 2, grid.cellHeight / 3)
            // The right part of the cell of Notes: Clock goes behind it, not into it
            const to = grid.mapToItem(root, grid.cellWidth * 1.9, grid.cellHeight / 3)
            mousePress(root, from.x, from.y)
            wait(1000)
            for (let step = 1; step <= 10; step++) {
                mouseMove(root, from.x + (to.x - from.x) * step / 10, from.y + (to.y - from.y) * step / 10, 20)
            }
            wait(300)
            mouseRelease(root, to.x, to.y)
            compare(view.model.get(0).object, apps[1])
            compare(view.model.get(1).object, apps[0])
            compare(layoutModel.calls, ["order f1 notes.desktop,clock.desktop,chess.desktop"])
        }

        // A held app that does not move shows its context menu. In the new UI the drawer, and so the launcher, is
        // hidden while a home screen folder is open.
        function test_contextMenuShowsWithHiddenLauncher() {
            const shown = createHome()
            const view = openHomeFolder(shown.home)
            shown.launcher.visible = false
            const grid = appsGrid(view)
            wait(300)
            mousePress(grid, grid.cellWidth / 2, grid.cellHeight / 3)
            wait(1800)
            mouseRelease(grid, grid.cellWidth / 2, grid.cellHeight / 3)
            compare(shown.launcher.contextMenuItem, apps[0])
            const uninstall = findItem(root, (child) => child.text === "Uninstall")
            verify(uninstall)
            verify(uninstall.visible, "the context menu shows")
            shown.launcher.contextMenuItem = null
        }

        // The last but one app dragged out: one app is no folder
        function test_folderOfOneCloses() {
            const shown = createHome()
            shown.home.openFolder("f2", "Pair", "", ["clock.desktop", "notes.desktop"])
            const view = folderView()
            tryCompare(view, "count", 2)
            view.model.parentFolder.moveToFolder(apps[1], view.model.parentFolder, 1)
            tryCompare(movedOut, "count", 1)
            tryVerify(() => !view.model, 1000, "the folder is closed")
            verify(!shown.home.folderOpen)
        }
    }
}
