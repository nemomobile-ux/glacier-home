import QtQuick
import QtTest
import "../../src/qml/compositor"

// Edge swipes over an app on a 400x800 panel. contentAngle is the clockwise angle of the app content: at 90 degrees
// the bottom of the content is the left edge of the panel.
Item {
    id: root
    width: 400
    height: 800

    Component {
        id: areaComponent
        ScreenGestureArea {
            anchors.fill: parent
        }
    }

    TestCase {
        name: "ScreenGestureArea"
        when: windowShown

        property Item area
        property SignalSpy spy: SignalSpy {
            signalName: "gestureFinished"
        }

        function swipe(angle, fromX, fromY, toX, toY) {
            area = createTemporaryObject(areaComponent, root, { contentAngle: angle })
            spy.target = area
            spy.clear()
            mousePress(area, fromX, fromY)
            mouseMove(area, (fromX + toX) / 2, (fromY + toY) / 2)
            mouseMove(area, toX, toY)
            mouseRelease(area, toX, toY)
            compare(spy.count, 1)
            return spy.signalArguments[0][0]
        }

        function test_swipes_data() {
            return [
                { tag: "portrait, from the bottom", angle: 0, from: [200, 795], to: [200, 400], gesture: "up" },
                { tag: "portrait, from the right", angle: 0, from: [395, 400], to: [100, 400], gesture: "left" },
                { tag: "landscape 90, from the bottom", angle: 90, from: [5, 400], to: [300, 400], gesture: "up" },
                { tag: "landscape 90, from the right", angle: 90, from: [200, 795], to: [200, 400], gesture: "left" },
                { tag: "landscape 90, from the top", angle: 90, from: [395, 400], to: [100, 400], gesture: "down" },
                { tag: "landscape 270, from the bottom", angle: 270, from: [395, 400], to: [100, 400], gesture: "up" },
                { tag: "landscape 270, from the left", angle: 270, from: [200, 795], to: [200, 400], gesture: "right" },
                { tag: "inverted portrait, from the bottom", angle: 180, from: [200, 5], to: [200, 400], gesture: "up" }
            ]
        }

        function test_swipes(data) {
            compare(swipe(data.angle, data.from[0], data.from[1], data.to[0], data.to[1]), data.gesture)
        }
    }
}
