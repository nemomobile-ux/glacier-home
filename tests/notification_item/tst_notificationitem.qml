import QtQuick
import QtTest

import "../../src/qml/notifications"

// The image of a notification in the list: the image-path hint (for example the photo of a contact), else the app icon
Item {
    id: root
    width: 720
    height: 1000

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
              userRemovable: true },
            { appName: "Messages", summary: "Aisha Rahman", body: "Hi", appIcon: root.appIconPath,
              hints: { "image-path": "file:///nonexistent/photo.jpg" }, timestamp: new Date(), progress: 0,
              hasProgress: false, remoteActions: [], userRemovable: true },
            { appName: "Messages", summary: "Aisha Rahman", body: "Hi", appIcon: root.appIconPath,
              hints: { "image-path": "file://" + root.photoPath }, timestamp: new Date(), progress: 0,
              hasProgress: false, remoteActions: [], userRemovable: true }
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

    // A missed call as commhistoryd posts it: generated action names, the text is in displayName
    ActionNotification {
        id: missedCall
        remoteActions: [{ "name": "action_1798620359_1", "displayName": "Call back",
                          "service": "com.jolla.voicecall.ui",
                          "path": "/", "iface": "com.jolla.voicecall.ui", "method": "dial", "arguments": ["123"] },
                        { "name": "dismiss", "service": "org.example.Calls", "path": "/", "iface": "org.example.Calls",
                          "method": "dismiss", "arguments": [] }]
    }

    NotificationItem {
        id: missedCallItem
        y: 400
        width: 720
        notification: missedCall
    }

    // A progress notification that the app left at 0 %: lipstick says that the user may remove it
    ActionNotification {
        id: progress
        hasProgress: true
    }

    NotificationItem {
        id: progressItem
        y: 600
        width: 720
        notification: progress
    }

    ActionNotification {
        id: fixed
        userRemovable: false
    }

    NotificationItem {
        id: fixedItem
        y: 800
        width: 720
        notification: fixed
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

        function actionLabels(item) {
            const labels = []
            const buttons = findChild(item, "actionButton").parent.children
            for (let i = 0; i < buttons.length; i++) {
                // The label is the child with a text
                const children = buttons[i].objectName === "actionButton" ? buttons[i].children : []
                for (let j = 0; j < children.length; j++) {
                    if (children[j].text !== undefined) {
                        labels.push(children[j])
                    }
                }
            }
            return labels
        }

        // The button shows displayName; the action name only when there is no displayName
        function test_actionDisplayName() {
            const labels = actionLabels(missedCallItem)
            compare(labels.length, 2)
            compare(labels[0].text, "Call back")
            compare(labels[1].text, "dismiss")
        }

        // The faint button background must not fade the text with it
        function test_actionTextOpacity() {
            const label = actionLabels(missedCallItem)[0]
            let opacity = 1
            for (let item = label; item; item = item.parent) {
                opacity *= item.opacity
            }
            compare(opacity, 1)
            // The background is the text color, only transparent
            const background = label.parent.color
            verify(Qt.colorEqual(Qt.alpha(background, 1), label.color))
            verify(background.a > 0 && background.a < 0.5)
        }

        function test_swipeRemovesProgressNotification() {
            mouseDrag(progressItem, 100, progressItem.height / 2, 500, 0)
            tryCompare(progress, "closeCount", 1)
        }

        function test_swipeKeepsNotRemovable() {
            mouseDrag(fixedItem, 100, fixedItem.height / 2, 500, 0)
            wait(500)
            compare(fixed.closeCount, 0)
            tryCompare(fixedItem, "x", 0)
        }

        function test_imageOfNotification() {
            const item = list.itemAt(0) as NotificationItem
            compare(item.appIcon.source.toString(), "file://" + root.photoPath)
        }

        // A photo that does not load: the app icon, not the Glacier logo
        function test_brokenPhoto() {
            const item = list.itemAt(2) as NotificationItem
            tryCompare(item.appIcon, "status", Image.Ready)
            compare(item.appIcon.source.toString(), "file://" + root.appIconPath)
        }

        // commhistoryd sends the photo as a URL; the app icon is on its corner
        function test_photoUrlWithBadge() {
            const item = list.itemAt(3) as NotificationItem
            compare(item.appIcon.source.toString(), "file://" + root.photoPath)
            const badge = findChild(item, "notificationBadge")
            tryCompare(badge, "visible", true)
            compare(badge.source.toString(), "file://" + root.appIconPath)
        }

        function test_appIconWithoutImage() {
            const item = list.itemAt(1) as NotificationItem
            compare(item.appIcon.source.toString(), "file://" + root.appIconPath)
        }
    }
}
