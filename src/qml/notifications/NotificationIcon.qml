// SPDX-License-Identifier: BSD-3-Clause
import QtQuick
import Nemo
import Nemo.Controls

import "NofiticationImage.js" as NotificationImage

// The image of a notification: the photo of a contact with the app icon on its corner, else the icon of the
// notification or the app icon. An image that does not load gives way to the next one.
Item {
    id: notificationIcon

    // The image-path hint and the app icon of the notification
    property string image
    property string appIcon

    readonly property alias mainImage: shownImage
    readonly property alias badge: badgeImage
    readonly property string photoUrl: NotificationImage.isPhoto(image, appIcon)
                                       ? NotificationImage.notificationImage(image, "") : ""
    readonly property string iconUrl: themed(NotificationImage.notificationImage(photoUrl !== "" ? "" : image, appIcon))
    readonly property bool hasPhoto: photoUrl !== "" && shownImage.source.toString() === photoUrl
                                     && shownImage.status === Image.Ready

    property string failedPhoto
    property string failedIcon

    // Theme icons are black glyphs: in the text color they show on the dark card
    function themed(url) {
        return url.indexOf("image://theme/") === 0 && url.indexOf("?") < 0 ? url + "?" + Theme.textColor : url
    }

    Rectangle {
        anchors.fill: parent
        radius: width * 0.35
        color: Theme.textColor
        opacity: 0.12
    }

    Rectangle {
        anchors.fill: parent
        radius: width * 0.35
        color: "transparent"
        clip: true

        Image {
            id: shownImage
            anchors.fill: parent
            fillMode: Image.PreserveAspectCrop
            smooth: true
            asynchronous: true
            visible: status === Image.Ready
            source: {
                if (notificationIcon.photoUrl !== "" && notificationIcon.photoUrl !== notificationIcon.failedPhoto) {
                    return notificationIcon.photoUrl
                }
                if (notificationIcon.iconUrl !== notificationIcon.failedIcon) {
                    return notificationIcon.iconUrl
                }
                return NotificationImage.defaultIcon
            }
            onStatusChanged: {
                if (status !== Image.Error) {
                    return
                }
                if (source.toString() === notificationIcon.photoUrl) {
                    notificationIcon.failedPhoto = notificationIcon.photoUrl
                } else if (source.toString() === notificationIcon.iconUrl) {
                    notificationIcon.failedIcon = notificationIcon.iconUrl
                }
            }
        }
    }

    NemoIcon {
        anchors.centerIn: parent
        width: parent.width * 0.45
        height: width
        source: "image://theme/application-x-executable"
        color: Theme.textColor
        visible: shownImage.status !== Image.Ready
    }

    // Keeps the app icon apart from the photo
    Rectangle {
        anchors.centerIn: badgeImage
        width: badgeImage.width + Theme.itemSpacingExtraSmall
        height: width
        radius: width / 2
        color: Theme.backgroundColor
        visible: badgeImage.visible
    }

    Image {
        id: badgeImage
        objectName: "notificationBadge"
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        width: Math.round(parent.width * 0.4)
        height: width
        fillMode: Image.PreserveAspectFit
        sourceSize.width: width
        sourceSize.height: height
        source: notificationIcon.hasPhoto && notificationIcon.appIcon !== ""
                ? notificationIcon.themed(NotificationImage.notificationImage("", notificationIcon.appIcon)) : ""
        visible: status === Image.Ready
    }
}
