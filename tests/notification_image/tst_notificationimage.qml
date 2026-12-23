import QtQuick
import QtTest

import "../../src/qml/notifications/NofiticationImage.js" as NotificationImage

// Services such as commhistoryd name Sailfish OS theme icons, which the Glacier theme does not have: without an alias
// the notification shows the fallback image instead of an icon.
TestCase {
    name: "NotificationImage"

    function test_sailfishIconNames_data() {
        return [
            { tag: "missed call", icon: "icon-lock-missed-call", expected: "image://theme/phone-slash" },
            { tag: "sms", icon: "icon-lock-sms", expected: "image://theme/sms" },
            { tag: "voicemail", icon: "icon-lock-voicemail", expected: "image://theme/voicemail" },
            { tag: "battery", icon: "icon-system-battery", expected: "image://theme/battery" },
            { tag: "charging", icon: "icon-system-charging", expected: "image://theme/plug" },
            { tag: "usb", icon: "icon-system-usb", expected: "image://theme/usb" },
            { tag: "warning", icon: "icon-system-warning", expected: "image://theme/warning" }
        ]
    }

    function test_sailfishIconNames(data) {
        compare(NotificationImage.notificationImage("", data.icon), data.expected)
        compare(NotificationImage.notificationImage(data.icon, ""), data.expected)
    }

    function test_otherSources() {
        compare(NotificationImage.notificationImage("", "phone"), "image://theme/phone")
        compare(NotificationImage.notificationImage("/usr/share/icons/app.png", ""), "file:///usr/share/icons/app.png")
        compare(NotificationImage.notificationImage("", ""), NotificationImage.defaultIcon)
    }
}
