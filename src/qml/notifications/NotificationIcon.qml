/****************************************************************************************
**
** You may use this file under the terms of BSD license as follows:
**
** Redistribution and use in source and binary forms, with or without
** modification, are permitted provided that the following conditions are met:
**     * Redistributions of source code must retain the above copyright
**       notice, this list of conditions and the following disclaimer.
**     * Redistributions in binary form must reproduce the above copyright
**       notice, this list of conditions and the following disclaimer in the
**       documentation and/or other materials provided with the distribution.
**     * Neither the name of the author nor the
**       names of its contributors may be used to endorse or promote products
**       derived from this software without specific prior written permission.
**
** THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS" AND
** ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE IMPLIED
** WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE
** DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDERS OR CONTRIBUTORS BE LIABLE FOR
** ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES
** (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES;
** LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND
** ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT
** (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF THIS
** SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
**
****************************************************************************************/

import QtQuick
import Nemo

import "NofiticationImage.js" as NotificationImage

// The image of a notification: the photo (for example of the contact that sent an SMS) in a circle with the app icon
// on its corner, or the app icon alone when there is no photo or the photo does not load
Item {
    id: notificationIcon

    // The image-path hint and the app icon of the notification
    property string image
    property string appIcon

    readonly property bool hasPhoto: NotificationImage.isPhoto(image, appIcon) && photo.status === Image.Ready
    readonly property alias appIconImage: appIconImage

    // Not shown: the canvas paints it in a circle
    Image {
        id: photo
        anchors.fill: parent
        visible: false
        source: NotificationImage.isPhoto(notificationIcon.image, notificationIcon.appIcon)
                ? NotificationImage.notificationImage(notificationIcon.image, "") : ""
        sourceSize.width: width
        sourceSize.height: height
    }

    Canvas {
        id: roundPhoto
        anchors.fill: parent
        visible: notificationIcon.hasPhoto
        readonly property url picture: notificationIcon.hasPhoto ? photo.source : ""
        onPictureChanged: {
            if (picture.toString() !== "") {
                loadImage(picture, Qt.size(width, height))
            }
            requestPaint()
        }
        onImageLoaded: requestPaint()
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onPaint: {
            const context = getContext("2d")
            context.clearRect(0, 0, width, height)
            if (picture.toString() === "" || !isImageLoaded(picture)) {
                return
            }
            context.save()
            context.beginPath()
            context.arc(width / 2, height / 2, Math.min(width, height) / 2, 0, 2 * Math.PI)
            context.clip()
            // The middle of the photo fills the circle, as Image.PreserveAspectCrop
            const scale = Math.max(width / photo.implicitWidth, height / photo.implicitHeight)
            const photoWidth = photo.implicitWidth * scale
            const photoHeight = photo.implicitHeight * scale
            context.drawImage(picture, (width - photoWidth) / 2, (height - photoHeight) / 2, photoWidth, photoHeight)
            context.restore()
        }
    }

    // Keeps the app icon apart from the photo
    Rectangle {
        anchors.centerIn: appIconImage
        width: appIconImage.width + Theme.itemSpacingExtraSmall
        height: width
        radius: width / 2
        color: Theme.backgroundColor
        visible: notificationIcon.hasPhoto && appIconImage.visible
    }

    Image {
        id: appIconImage

        // The image-path hint is shown here when it is an icon, not a photo
        readonly property url wanted: NotificationImage.notificationImage(
            NotificationImage.isPhoto(notificationIcon.image, notificationIcon.appIcon) ? "" : notificationIcon.image,
            notificationIcon.appIcon)
        // An icon that does not load shows the Glacier logo until the notification names another one
        property string failed

        anchors.right: parent.right
        anchors.bottom: parent.bottom
        width: notificationIcon.hasPhoto ? Math.round(notificationIcon.width * 0.4) : notificationIcon.width
        height: width
        fillMode: Image.PreserveAspectFit
        sourceSize.width: width
        sourceSize.height: height
        visible: !notificationIcon.hasPhoto || notificationIcon.appIcon !== ""
        source: wanted.toString() === failed ? NotificationImage.defaultIcon : wanted
        onStatusChanged: {
            if (status === Image.Error) {
                failed = wanted.toString()
            }
        }
    }
}
