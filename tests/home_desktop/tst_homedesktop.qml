import QtQuick
import QtQuick.Window
import QtTest
import "../../src/qml/mainscreen"

Item {
    id: root
    // A landscape screen as in the VM; the offscreen screen is 800 x 800, so the shorter side is the same
    width: 1280
    height: 800

    // Replace the objects of the home screen that the desktop uses
    Item {
        id: statusbar
        height: Math.round(Math.min(Screen.width, Screen.height) * 0.07)
    }

    Component {
        id: appComponent
        QtObject {
            property string title
            property string filePath
            property string iconId: ""
            property bool isLaunching: false
        }
    }

    // Apps of the launcher, found by their desktop file
    ListModel {
        id: launcherApps
        property var apps: []
        property int itemCount: apps.length
        function get(index) { return apps[index] }
        // The launcher has no folders here, so all apps are in the top level
        property var allItems: launcherApps
    }

    // The home screen layout: one column of apps, one per row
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

    TestCase {
        name: "HomeDesktop"
        when: windowShown

        function findLabels(item, found) {
            for (let i = 0; i < item.children.length; i++) {
                const child = item.children[i]
                if (child.maximumLineCount === 2 && child.visible && child.text.length > 0) {
                    found.push(child)
                }
                findLabels(child, found)
            }
            return found
        }

        function test_rowsDoNotOverlap() {
            const apps = []
            for (let row = 0; row < 6; row++) {
                // Long names would wrap to a second line
                const name = row % 2 ? "App " + row : "Application with a long name " + row
                const filePath = "/apps/" + row + ".desktop"
                apps.push(createTemporaryObject(appComponent, root, { "title": name, "filePath": filePath }))
                layoutModel.append({ "location": "desktop", "page": 0, "itemType": "app", "gridX": 0, "gridY": row,
                                         "desktopFile": row + ".desktop", "widthCells": 1, "heightCells": 1 })
            }
            launcherApps.apps = apps
            createTemporaryObject(desktopComponent, root)
            let labels = []
            tryVerify(() => {
                labels = findLabels(root, [])
                return labels.length === 6
            })
            // The icons move into their cells with an animation
            wait(500)
            labels.sort((a, b) => a.mapToItem(root, 0, 0).y - b.mapToItem(root, 0, 0).y)
            for (let i = 1; i < labels.length; i++) {
                const above = labels[i - 1]
                verify(above.contentHeight <= above.height + 1, above.text + ": text " + above.contentHeight
                       + " high in a label " + above.height + " high")
                const aboveBottom = above.mapToItem(root, 0, above.height).y
                // The icon of the next row starts below the label above; a wide screen has more icons in a row
                const icon = labels[i].parent.children[0]
                const iconTop = icon.mapToItem(root, 0, 0).y
                if (labels[i].mapToItem(root, 0, 0).y === above.mapToItem(root, 0, 0).y) {
                    continue
                }
                verify(iconTop >= aboveBottom,
                       "row " + i + ": icon top " + iconTop + ", label above ends " + aboveBottom)
            }
            layoutModel.clear()
        }

        function findFolderView(item) {
            for (let i = 0; i < item.children.length; i++) {
                const child = item.children[i]
                if (child.folderApps !== undefined && child.folderId !== undefined) {
                    return child
                }
                const found = findFolderView(child)
                if (found) {
                    return found
                }
            }
            return null
        }

        // A vertical swipe over an open folder scrolls its apps: MainScreen opens the app drawer only when
        // folderOpen is false
        function test_folderOpenWhileFolderShown() {
            const home = createTemporaryObject(desktopComponent, root)
            compare(home.folderOpen, false)
            const folderView = findFolderView(home)
            verify(folderView)
            folderView.open("f1", "Tools", [])
            tryCompare(home, "folderOpen", true)
            home.closeFolder()
            tryCompare(home, "folderOpen", false)
        }
    }
}
