import QtQuick
import QtTest
import Nemo
import Nemo.Configuration
import "../../src/qml/applauncher"

Item {
    id: root
    width: 360
    height: 720

    readonly property string windowAnimationKey: "/home/glacier/homeScreen/windowAnimation"

    // The folder view covers the whole home screen
    Item {
        id: desktop
        width: root.width
        height: root.height
    }

    // The model of an open folder: LauncherFolderItem; an empty one closes at once
    ListModel {
        id: openFolder
        property string title: "Games"
        Component.onCompleted: append({ object: gamesFolder.apps[0] })
    }

    // A folder of the launcher grid: LauncherFolderItem with two apps
    QtObject {
        id: gamesFolder
        property string title: "Games"
        property int type: 1
        readonly property int itemCount: apps.length
        property list<QtObject> apps: [
            QtObject {
                property string title: "Chess"
                property string iconId: ""
                property int type: 0
                property bool isLaunching: false
            },
            QtObject {
                property string title: "Mines"
                property string iconId: ""
                property int type: 0
                property bool isLaunching: false
            }
        ]
        function get(index) {
            return apps[index]
        }
    }

    Component {
        id: folderViewComponent
        FolderView {}
    }

    // Like the grid of AppLauncher.qml: the Loader gives the delegate modelData and cellIndex
    Component {
        id: launcherGridComponent
        Flickable {
            id: launcherGrid
            property bool isRootFolder: true
            property int folderIndex: -1
            property bool newFolder: false
            property alias folderIcon: loader.item
            width: root.width
            height: root.height

            Loader {
                id: loader
                property QtObject modelData: QtObject {
                    property QtObject object: gamesFolder
                }
                property int cellIndex: 0
                width: 120
                height: 140
                sourceComponent: LauncherItemFolder {
                    parent: launcherGrid
                    isFolder: true
                }
            }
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
        name: "HomeFolder"
        when: windowShown

        function init() {
            ConfigurationStore.values = {}
            gamesFolder.apps[0].isLaunching = false
            gamesFolder.apps[1].isLaunching = false
        }

        function test_openAndCloseFast() {
            const folderView = createTemporaryObject(folderViewComponent, root)
            compare(folderView.opacity, 0)
            folderView.model = openFolder
            // It fades in, and the fade does not feel slow
            verify(folderView.opacity < 1)
            tryCompare(folderView, "opacity", 1, 300)
            folderView.closeFolder()
            verify(folderView.opacity > 0)
            tryCompare(folderView, "opacity", 0, 300)
            compare(folderView.visible, false)
        }

        function test_noAnimationWhenWindowAnimationOff() {
            ConfigurationStore.values = { [windowAnimationKey]: false }
            const folderView = createTemporaryObject(folderViewComponent, root)
            folderView.model = openFolder
            compare(folderView.opacity, 1)
            folderView.closeFolder()
            compare(folderView.opacity, 0)
            compare(folderView.visible, false)
        }

        function test_folderIconShowsLaunch() {
            const grid = createTemporaryObject(launcherGridComponent, root)
            verify(grid.folderIcon)
            const spinner = findItem(grid.contentItem, (child) => typeof child.start === "function"
                                                                && typeof child.stop === "function")
            verify(spinner, "the folder icon has no launch spinner")
            compare(spinner.enabled, false)
            gamesFolder.apps[1].isLaunching = true
            compare(spinner.enabled, true)
            gamesFolder.apps[1].isLaunching = false
            compare(spinner.enabled, false)
        }
    }
}
