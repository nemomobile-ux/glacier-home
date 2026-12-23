import QtQuick
import QtTest

import "../../src/qml/notifications"

// The image of a notification in the list: the photo of the contact (the image-path hint) in a circle with the app
// icon on its corner, else the app icon alone; the app name above the summary
Item {
    id: root
    width: 720
    height: 800

    // An image of the source tree stands in for the app icon, a red square for the photo
    readonly property string appIconPath: Qt.resolvedUrl("../../src/qml/images/notification-circle.png").toString()
        .replace("file://", "")
    readonly property string photoPath: Qt.resolvedUrl("photo.png").toString().replace("file://", "")

    function notification(image) {
        return { appName: "Messages", summary: "Aisha Rahman", body: "Hi", appIcon: root.appIconPath,
                 hints: image === undefined ? {} : { "image-path": image }, timestamp: new Date(), progress: 0,
                 hasProgress: false, remoteActions: [], userRemovable: true }
    }

    // The notifications as lipstick gives them to the list: the image is only in the hints
    Column {
        Repeater {
            id: list
            model: [
                root.notification(root.photoPath),
                root.notification(),
                root.notification("/nonexistent/photo.jpg"),
                // commhistoryd sends the avatar of the contact as a URL
                root.notification("file://" + root.photoPath)
            ]
            delegate: NotificationItem {
                width: 720
            }
        }
    }

    TestCase {
        name: "NotificationItem"
        when: windowShown

        function isRed(image, x, y) {
            return Qt.colorEqual(image.pixel(x, y), "red")
        }

        function test_photo_data() {
            return [
                { tag: "path", index: 0 },
                { tag: "url", index: 3 }
            ]
        }

        // The photo in a circle, and the app icon in its corner
        function test_photo(data) {
            const icon = (list.itemAt(data.index) as NotificationItem).appIcon
            tryCompare(icon, "hasPhoto", true)
            compare(icon.appIconImage.source.toString(), "file://" + root.appIconPath)
            verify(icon.appIconImage.visible)
            verify(icon.appIconImage.width < icon.width / 2)
            let image
            tryVerify(() => {
                image = grabImage(icon)
                return isRed(image, icon.width / 2, icon.height / 2)
            }, 5000, "the photo is painted")
            verify(isRed(image, icon.width / 2, 2), "the top of the circle")
            verify(!isRed(image, 1, 1), "the corner")
        }

        function test_noPhoto() {
            const icon = (list.itemAt(1) as NotificationItem).appIcon
            compare(icon.hasPhoto, false)
            compare(icon.appIconImage.source.toString(), "file://" + root.appIconPath)
            compare(icon.appIconImage.width, icon.width)
        }

        // A photo that does not load: the app icon, not the Glacier logo
        function test_brokenPhoto() {
            const icon = (list.itemAt(2) as NotificationItem).appIcon
            tryCompare(icon.appIconImage, "status", Image.Ready)
            compare(icon.hasPhoto, false)
            compare(icon.appIconImage.source.toString(), "file://" + root.appIconPath)
            compare(icon.appIconImage.width, icon.width)
        }

        function test_appNameAboveSummary() {
            const item = list.itemAt(0) as NotificationItem
            compare(item.appName.text, "Messages")
            verify(item.appName.visible)
            const name = item.appName.mapToItem(item, 0, 0)
            const summary = item.appSummary.mapToItem(item, 0, 0)
            verify(name.y + item.appName.height <= summary.y, "the app name is above the summary")
            compare(name.x, summary.x)
        }
    }
}
