import QtQuick
import QtTest
import org.nemomobile.lipstick

import "../../src/qml/notifications"

// The notification banner turns with the screen, like the status bar of the compositor
Item {
    id: root
    width: 1280
    height: 800

    // The presenter of lipstick, a context property of the banner window
    QtObject {
        id: notificationPreviewPresenter
        property QtObject notification: null
        function showNextNotification() { }
    }

    NotificationPreview {
        id: preview
    }

    TestCase {
        name: "NotificationBanner"
        when: windowShown

        function cleanup() {
            Lipstick.compositor.screenOrientation = Qt.PrimaryOrientation
        }

        // The angle by which the compositor turns its status bar
        function statusbarAngle(orientation) {
            const a = Screen.angleBetween(orientation, Screen.primaryOrientation)
            return ((a % 360) + 360) % 360
        }

        // The top edge of the banner, in window coordinates
        function bannerTopEdge() {
            const banner = preview.children[0]
            const a = banner.mapToItem(root, 0, 0)
            const b = banner.mapToItem(root, banner.width, 0)
            return { "x1": Math.round(a.x), "y1": Math.round(a.y), "x2": Math.round(b.x), "y2": Math.round(b.y) }
        }

        function test_turnsWithTheScreen_data() {
            return [
                { tag: "landscape", orientation: Qt.LandscapeOrientation },
                { tag: "portrait", orientation: Qt.PortraitOrientation },
                { tag: "inverted landscape", orientation: Qt.InvertedLandscapeOrientation },
                { tag: "inverted portrait", orientation: Qt.InvertedPortraitOrientation }
            ]
        }

        function test_turnsWithTheScreen(data) {
            Lipstick.compositor.screenOrientation = data.orientation
            const angle = statusbarAngle(data.orientation)
            compare(preview.rotation, angle)
            const turned = angle % 180 !== 0
            // The banner is as wide as the screen is in this orientation
            compare(preview.children[0].width, turned ? root.height : root.width)
            // The banner lies along one edge of the window and covers it
            const edge = bannerTopEdge()
            const length = Math.abs(edge.x2 - edge.x1) + Math.abs(edge.y2 - edge.y1)
            compare(length, turned ? root.height : root.width)
        }
    }
}
