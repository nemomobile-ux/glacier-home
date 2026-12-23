import QtQuick
import QtTest

import "../../src/qml/notifications"

// The image of a notification in the list: the image-path hint (for example the photo of a contact), else the app icon
Item {
    id: root
    width: 720
    height: 400

    // Two images of the source tree stand in for the app icon and the photo; a missing file would show the Glacier logo
    readonly property string appIconPath: Qt.resolvedUrl("../../src/qml/images/notification-circle.png").toString()
        .replace("file://", "")
    readonly property string photoPath: Qt.resolvedUrl("../../src/qml/images/button_default.png").toString()
        .replace("file://", "")

    // The notifications as lipstick gives them to the list: the image is only in the hints
    Repeater {
        id: list
        model: [
            { appName: "Messages", summary: "Aisha Rahman", body: "Hi", appIcon: root.appIconPath,
              hints: { "image-path": root.photoPath }, timestamp: new Date(), progress: 0,
              hasProgress: false, remoteActions: [], userRemovable: true },
            { appName: "Messages", summary: "+447700900999", body: "Hi", appIcon: root.appIconPath,
              hints: {}, timestamp: new Date(), progress: 0, hasProgress: false, remoteActions: [],
              userRemovable: true }
        ]
        delegate: NotificationItem {
            width: 720
        }
    }

    TestCase {
        name: "NotificationItem"
        when: windowShown

        function test_imageOfNotification() {
            const item = list.itemAt(0) as NotificationItem
            compare(item.appIcon.source.toString(), "file://" + root.photoPath)
        }

        function test_appIconWithoutImage() {
            const item = list.itemAt(1) as NotificationItem
            compare(item.appIcon.source.toString(), "file://" + root.appIconPath)
        }
    }
}
