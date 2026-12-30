import QtQuick
import QtTest
import "../../src/qml/mainscreen"

Item {
    id: root
    width: 800
    height: 1280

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
            property string iconId: ""
            property bool isLaunching: false
        }
    }

    // The launcher with two apps, found by their desktop file
    QtObject {
        id: launcherApps
        property var apps: [appComponent.createObject(launcherApps, { "title": "A", "filePath": "/apps/a.desktop" }),
                            appComponent.createObject(launcherApps, { "title": "B", "filePath": "/apps/b.desktop" })]
        property int itemCount: apps.length
        function get(index) { return apps[index] }
        property var allItems: launcherApps
    }

    // The home screen layout: two apps next to each other
    ListModel {
        id: layoutModel
        property int foldersCreated: 0

        // As HomescreenAppModel: a new folder resets the model, so every icon is created again
        function createDesktopFolder(appA, appB, gridX, gridY, page, name, color) {
            foldersCreated++
            clear()
        }
    }

    Component {
        id: desktopComponent
        HomeDesktop {
            width: root.width
            height: root.height
            launcherModel: launcherApps
            homescreenModel: layoutModel
            dockTopY: root.height - 150
        }
    }

    SignalSpy {
        id: dragStarted
        signalName: "iconDragStarted"
    }

    SignalSpy {
        id: dragEnded
        signalName: "iconDragEnded"
    }

    TestCase {
        name: "HomeFolderDrop"
        when: windowShown

        function findIcon(item, desktopFile) {
            for (let i = 0; i < item.children.length; i++) {
                const child = item.children[i]
                if (child.desktopFile === desktopFile) {
                    return child
                }
                const found = findIcon(child, desktopFile)
                if (found) {
                    return found
                }
            }
            return null
        }

        // The home screen turns the system swipes off while an icon is lifted and on again at iconDragEnded.
        // Without it no app could be minimized after an icon was dropped on another icon.
        function test_dropOnAppEndsDrag() {
            layoutModel.append({ "location": "desktop", "page": 0, "itemType": "app", "gridX": 0, "gridY": 0,
                                 "desktopFile": "a.desktop", "widthCells": 1, "heightCells": 1 })
            layoutModel.append({ "location": "desktop", "page": 0, "itemType": "app", "gridX": 1, "gridY": 0,
                                 "desktopFile": "b.desktop", "widthCells": 1, "heightCells": 1 })
            const desktop = createTemporaryObject(desktopComponent, root)
            dragStarted.target = desktop
            dragEnded.target = desktop
            const iconA = findIcon(desktop, "a.desktop")
            const iconB = findIcon(desktop, "b.desktop")
            verify(iconA)
            verify(iconB)
            waitForRendering(iconA)
            const start = iconA.mapToItem(root, iconA.width / 2, iconA.height / 2)
            const end = iconB.mapToItem(root, iconB.width / 2, iconB.height / 2)
            mousePress(root, start.x, start.y)
            wait(1000)
            compare(dragStarted.count, 1)
            for (let step = 1; step <= 10; step++) {
                mouseMove(root, start.x + (end.x - start.x) * step / 10, start.y + (end.y - start.y) * step / 10)
            }
            mouseRelease(root, end.x, end.y)
            compare(layoutModel.foldersCreated, 1)
            compare(dragEnded.count, 1)
        }
    }
}
