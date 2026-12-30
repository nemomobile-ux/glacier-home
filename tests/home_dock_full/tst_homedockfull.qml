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
            property string title: "App"
            property string filePath: "/apps/app.desktop"
            property string iconId: ""
            property bool isLaunching: false
        }
    }

    // The launcher with one app, found by its desktop file
    QtObject {
        id: launcherApps
        property var app: appComponent.createObject(launcherApps)
        property int itemCount: 1
        function get(index) { return app }
        property var allItems: launcherApps
    }

    // The home screen layout: one app in the first cell
    ListModel {
        id: layoutModel
        ListElement {
            location: "desktop"; page: 0; itemType: "app"; gridX: 0; gridY: 0; desktopFile: "app.desktop"
            widthCells: 1; heightCells: 1
        }
    }

    Component {
        id: desktopComponent
        HomeDesktop {
            width: root.width
            height: root.height
            launcherModel: launcherApps
            homescreenModel: layoutModel
            // The dock takes the lowest 150 pixels
            dockTopY: root.height - 150
        }
    }

    SignalSpy {
        id: movedToDock
        signalName: "moveIconToDock"
    }

    TestCase {
        name: "HomeDockFull"
        when: windowShown

        function findIcon(item) {
            for (let i = 0; i < item.children.length; i++) {
                const child = item.children[i]
                if (child.desktopFile === "app.desktop") {
                    return child
                }
                const found = findIcon(child)
                if (found) {
                    return found
                }
            }
            return null
        }

        // Lifts the icon, drags it onto the dock and drops it there; returns the icon
        function dropOnDock(dockFull) {
            const desktop = createTemporaryObject(desktopComponent, root, { "dockFull": dockFull })
            movedToDock.target = desktop
            movedToDock.clear()
            const icon = findIcon(desktop)
            verify(icon)
            waitForRendering(icon)
            const start = icon.mapToItem(root, icon.width / 2, icon.height / 2)
            mousePress(root, start.x, start.y)
            wait(1000)
            const end = Qt.point(root.width / 2, root.height - 75)
            for (let step = 1; step <= 10; step++) {
                mouseMove(root, start.x + (end.x - start.x) * step / 10, start.y + (end.y - start.y) * step / 10)
            }
            mouseRelease(root, end.x, end.y)
            return icon
        }

        function test_dropOnDock() {
            dropOnDock(false)
            compare(movedToDock.count, 1)
        }

        // A full dock has no slot for one more icon: the icon goes back to its cell
        function test_dropOnFullDock() {
            const icon = dropOnDock(true)
            compare(movedToDock.count, 0)
            tryCompare(icon, "x", 0)
            tryCompare(icon, "y", 0)
        }
    }
}
