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

    ActionNotification {
        id: reminder
        remoteActions: [{ "name": "snooze", "displayName": "Snooze", "service": "org.example.Reminders", "path": "/",
                          "iface": "org.example.Reminders", "method": "snooze", "arguments": ["42", true] }]
    }

    NotificationItem {
        id: reminderItem
        y: 200
        width: 720
        notification: reminder
    }

    TestCase {
        name: "NotificationItem"
        when: windowShown

        // Each argument of the action is one D-Bus argument, not one array of variants
        function test_actionArguments() {
            const button = findChild(reminderItem, "actionButton")
            verify(button)
            mouseClick(button)
            const dbus = findChild(reminderItem, "actionInterface")
            compare(dbus.calls.length, 1)
            compare(dbus.calls[0].method, "snooze")
            verify(Array.isArray(dbus.calls[0].args))
            compare(dbus.calls[0].args.length, 2)
            compare(dbus.calls[0].args[0], "42")
            compare(dbus.calls[0].args[1], true)
        }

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
