// SPDX-License-Identifier: BSD-3-Clause
import QtQuick
import QtTest

import "../../src/qml/notifications"

// The banner of a new notification: the photo of the contact (the image-path hint) with the app icon on its corner,
// else the app icon; the app name above the summary
Item {
    id: root
    width: 720
    height: 1280

    readonly property string appIconPath: Qt.resolvedUrl("../../src/qml/images/notification-circle.png").toString()
        .replace("file://", "")
    readonly property string photoPath: Qt.resolvedUrl("../notification_item/photo.png").toString()
        .replace("file://", "")

    // Stand-in for the presenter that lipstick gives the banner as a context property
    QtObject {
        id: notificationPreviewPresenter
        property var notification: null
        function showNextNotification() {
        }
    }

    NotificationPreview {
        id: preview
    }

    function show(image) {
        notificationPreviewPresenter.notification = null
        notificationPreviewPresenter.notification = {
            appName: "Messages", previewSummary: "Aisha Rahman", previewBody: "Hi", appIcon: root.appIconPath,
            hints: image === undefined ? {} : { "image-path": image }
        }
    }

    TestCase {
        name: "NotificationPreview"
        when: windowShown

        function test_photo_data() {
            return [
                { tag: "path", image: root.photoPath },
                { tag: "url", image: "file://" + root.photoPath }
            ]
        }

        function test_photo(data) {
            root.show(data.image)
            const icon = preview.icon
            tryCompare(icon, "hasPhoto", true)
            compare(icon.mainImage.source.toString(), "file://" + root.photoPath)
            tryCompare(icon.badge, "visible", true)
            compare(icon.badge.source.toString(), "file://" + root.appIconPath)
        }

        function test_noPhoto() {
            root.show()
            const icon = preview.icon
            tryCompare(icon.mainImage, "status", Image.Ready)
            compare(icon.hasPhoto, false)
            compare(icon.mainImage.source.toString(), "file://" + root.appIconPath)
            verify(!icon.badge.visible)
        }

        // A photo that does not load: the app icon, not the Glacier logo
        function test_brokenPhoto() {
            root.show("/nonexistent/photo.jpg")
            const icon = preview.icon
            tryCompare(icon.mainImage, "status", Image.Ready)
            compare(icon.hasPhoto, false)
            compare(icon.mainImage.source.toString(), "file://" + root.appIconPath)
        }

        function test_appNameAboveSummary() {
            root.show(root.photoPath)
            compare(preview.appName.text, "Messages")
            compare(preview.summary, "Aisha Rahman")
            const name = preview.appName.mapToItem(preview, 0, 0)
            const summary = preview.summaryLabel.mapToItem(preview, 0, 0)
            verify(name.y + preview.appName.height <= summary.y, "the app name is above the summary")
            compare(name.x, summary.x)
        }
    }
}
