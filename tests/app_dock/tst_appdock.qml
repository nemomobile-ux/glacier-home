import QtQuick
import QtTest
import QtQuick.Window
import "../../src/qml/mainscreen"

Item {
    id: root
    width: 800
    height: 1280

    AppDock {
        id: dock
        width: 760
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        dockApps: ["a.desktop", "b.desktop", "c.desktop", "d.desktop"]
    }

    Component {
        id: dockComponent
        AppDock {
            width: 760
            dockApps: ["a.desktop", "b.desktop", "c.desktop", "d.desktop"]
        }
    }

    SignalSpy {
        id: draggedOut
        target: dock
        signalName: "appDraggedOut"
    }

    TestCase {
        name: "AppDock"
        when: windowShown

        // Holds the icon of slot until it is lifted, then drags it by dx, dy and drops it
        function dragIcon(slot, dx, dy) {
            const x = dock.width / 4 * (slot + 0.5)
            const y = dock.height / 2
            mousePress(dock, x, y)
            wait(1000)
            for (let step = 1; step <= 10; step++) {
                mouseMove(dock, x + dx * step / 10, y + dy * step / 10)
            }
            mouseRelease(dock, x + dx, y + dy)
        }

        // The position of the drop, in the coordinates of the dock, goes to the home screen
        function test_dragOutKeepsDropPoint() {
            draggedOut.clear()
            dragIcon(1, 300, -600)
            compare(draggedOut.count, 1)
            compare(draggedOut.signalArguments[0][0], "b.desktop")
            fuzzyCompare(draggedOut.signalArguments[0][1], dock.width / 4 * 1.5 + 300, 2)
            fuzzyCompare(draggedOut.signalArguments[0][2], -600, 2)
        }

        // The size of the first app icon in the dock
        function iconSize(item) {
            for (let i = 0; i < item.children.length; i++) {
                const child = item.children[i]
                if (child.showLabel !== undefined) {
                    return child.iconSize
                }
                const size = iconSize(child)
                if (size > 0) {
                    return size
                }
            }
            return 0
        }

        // The icons follow the scaling as in the app drawer, and the 4 icons stay in one row of the dock
        function test_iconsScale() {
            const referenceWidth = Math.min(Screen.width, Screen.height)
            let lastIcon = 0
            for (const factor of [0.7, 1, 1.5, 2]) {
                const scaled = createTemporaryObject(dockComponent, root, { "sizeFactor": factor })
                const drawerIcon = referenceWidth / 4 * 0.58 * factor
                const slot = scaled.width / 4
                const icon = iconSize(scaled)
                const name = "factor " + factor + ": icon " + icon
                verify(icon > lastIcon, name + " after " + lastIcon)
                // As in the drawer, unless the slot of the dock is narrower
                verify(icon <= drawerIcon + 0.5, name + ", drawer " + drawerIcon)
                verify(Math.abs(icon - drawerIcon) < 0.5 || icon > slot * 0.8, name + " in a slot " + slot + " wide")
                verify(icon < slot, name + " in a slot " + slot + " wide")
                verify(scaled.height >= icon, name + " in a dock " + scaled.height + " high")
                lastIcon = icon
            }
        }
    }
}
