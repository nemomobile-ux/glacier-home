import QtQuick
import QtTest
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
    }
}
