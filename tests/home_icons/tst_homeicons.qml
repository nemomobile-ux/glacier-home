import QtQuick
import QtQuick.Window
import QtTest
import org.nemomobile.lipstick
import "../../src/qml/mainscreen"
import "../../src/qml/appswitcher"

Item {
    id: root
    width: 720
    height: 1280

    // Replace the objects of the home screen that the desktop uses
    Item {
        id: statusbar
        height: 40
    }

    // An app that sits in a launcher folder, as with the folders of glacier-home 1.x
    QtObject {
        id: folderApp
        property string title: "Fahrplan"
        property string filePath: "/usr/share/applications/harbour-fahrplan2.desktop"
        property string iconId: "harbour-fahrplan2"
        property bool isLaunching: false
        property int launches: 0
        function launchApplication() { launches++ }
    }

    QtObject {
        id: launcherFolder
        property string title: "Mobile linux"
        property int itemCount: 1
        function get(index) { return folderApp }
    }

    // The launcher: the top level has only the folder, allItems has every app
    QtObject {
        id: launcherApps
        property int itemCount: 1
        function get(index) { return launcherFolder }
        function rowCount() { return itemCount }
        property QtObject allItems: QtObject {
            property int itemCount: 1
            function get(index) { return folderApp }
        }
    }

    ListModel {
        id: layoutModel
    }

    Component {
        id: desktopComponent
        HomeDesktop {
            width: root.width
            height: root.height
            launcherModel: launcherApps
            homescreenModel: layoutModel
        }
    }

    Component {
        id: dockComponent
        AppDock {
            width: root.width
            launcherModel: launcherApps
            dockApps: ["harbour-fahrplan2.desktop"]
        }
    }

    Component {
        id: folderIconComponent
        HomescreenFolderIcon {
            width: 100
            height: 100
            launcherModel: launcherApps
            folderApps: ["harbour-fahrplan2.desktop"]
        }
    }

    Component {
        id: folderViewComponent
        DesktopFolderView {
            launcherModel: launcherApps
        }
    }

    // The switcher card of a running Fahrplan window that has no icon of its own
    QtObject {
        id: compositor
        function windowForId(id) {
            return { "appId": "harbour-fahrplan2", "title": "Fahrplan", "icon": "", "width": 720, "height": 1280 }
        }
    }

    ListModel {
        id: switcherModel
        ListElement { window: 1; icon: "" }
    }

    Component {
        id: switcherComponent
        Repeater {
            model: switcherModel
            SwitcherItem {
                launcherModel: launcherApps
            }
        }
    }

    TestCase {
        name: "HomeIcons"
        when: windowShown

        function cleanup() {
            layoutModel.clear()
            folderApp.launches = 0
            Lipstick.compositor = null
        }

        function test_desktopIconStartsAppInFolder() {
            layoutModel.append({ "location": "desktop", "page": 0, "itemType": "app", "gridX": 0, "gridY": 0,
                                   "desktopFile": "harbour-fahrplan2.desktop", "widthCells": 1, "heightCells": 1 })
            const desktop = createTemporaryObject(desktopComponent, root)
            compare(desktop.findApp("harbour-fahrplan2.desktop"), folderApp)
            // The icon moves into its cell with an animation
            wait(300)
            const p = desktop.mapFromItem(root, root.width / 8, statusbar.height + 60)
            mouseClick(desktop, p.x, p.y)
            compare(folderApp.launches, 1)
        }

        function test_dockFindsAppInFolder() {
            const dock = createTemporaryObject(dockComponent, root)
            compare(dock.findApp("harbour-fahrplan2.desktop"), folderApp)
        }

        function test_folderIconFindsAppInFolder() {
            const icon = createTemporaryObject(folderIconComponent, root)
            compare(icon.findApp("harbour-fahrplan2.desktop"), folderApp)
        }

        function test_folderViewFindsAppInFolder() {
            const view = createTemporaryObject(folderViewComponent, root)
            compare(view.findApp("harbour-fahrplan2.desktop"), folderApp)
        }

        function test_switcherCardShowsIconOfAppInFolder() {
            Lipstick.compositor = compositor
            const cards = createTemporaryObject(switcherComponent, root)
            compare(cards.itemAt(0).appIcon, "image://theme/harbour-fahrplan2")
        }
    }
}
