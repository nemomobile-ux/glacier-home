/****************************************************************************************
**
** Copyright (C) 2021-2024 Chupligin Sergey <neochapay@gmail.com>
** All rights reserved.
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
import Nemo.Controls
import Nemo.DBus
import Nemo.Notifications 1.0

import org.nemomobile.lipstick

import "NofiticationImage.js" as NotificationImage

Item {
    id: notifyArea

    width: parent ? parent.width : 0
    height: card.height
    clip: true

    property alias appIcon: appIconImage

    property var notification: (typeof modelData !== "undefined" ? modelData : null)
    property int groupedCount: 0
    property bool groupExpanded: false
    property bool showGroupHeader: false
    property var displayTimestamp: notification ? notification.timestamp : null

    signal groupToggleRequested()
    signal groupRemoveRequested()
    signal interacted()

    property string timeText: ""
    property int swipeTreshold: notifyArea.width / 3

    Timer {
        interval: 60000
        running: notifyArea.visible && notifyArea.displayTimestamp !== null && notifyArea.displayTimestamp !== undefined
        repeat: true
        onTriggered: notifyArea.refreshTimestamp()
    }

    readonly property bool hasProgress: notification && notification.hasProgress
    readonly property real progressValue: notification ? notification.progress : 0
    readonly property var remoteActions: {
        var actions = (notification && notification.remoteActions) ? notification.remoteActions : []
        var filtered = []
        for (var i = 0; i < actions.length; i++) {
            var a = actions[i]
            var name = a && a.name ? String(a.name).toLowerCase() : ""
            if (name !== "default") {
                filtered.push(a)
            }
        }
        return filtered
    }

    DBusInterface {
        id: dbus
        objectName: "actionInterface"

        function invokeRemoteAction(action) {
            dbus.service = action.service
            dbus.path = action.path
            dbus.iface = action.iface
            // The arguments come from C++ as one list; a JS array makes each of them one D-Bus argument
            dbus.call(action.method, Array.from(action.arguments || []))
        }
    }

    function refreshTimestamp() {
        var ts = displayTimestamp
        if (!ts) {
            timeText = ""
            return
        }
        var d = new Date(ts)
        timeText = Qt.formatTime(d, Qt.DefaultLocaleShortDate)
    }

    function invokePrimaryAction() {
        if (!notification) {
            return
        }
        if (LipstickSettings.lockscreenVisible === true) {
            return
        }
        notification.actionInvoked("default")
    }

    function dismissNotification() {
        if (!notification) {
            return
        }
        if (notification.userRemovable) {
            slideAnimation.start()
        }
    }

    MouseArea {
        id: notifyMouseArea
        anchors.fill: card
        drag.target: notifyArea
        drag.axis: Drag.XAxis
        drag.minimumX: -notifyArea.width
        drag.maximumX: notifyArea.width
        onPressed: notifyArea.interacted()
        drag.onActiveChanged: {
            if (!drag.active) {
                // While the progress still changes, lipstick says that the notification is not userRemovable
                if (notification && notification.userRemovable
                        && (notifyArea.x < -swipeTreshold || notifyArea.x > swipeTreshold)) {
                    if (notifyArea.x > 0) {
                        slideAnimation.start()
                    } else {
                        slideReverseAnimation.start()
                    }
                } else {
                    slideBackAnimation.start()
                }
            }
        }
        onClicked: {
            if (groupedCount > 1) {
                notifyArea.groupToggleRequested()
                return
            }
            invokePrimaryAction()
        }
    }

    NumberAnimation {
        id: slideAnimation
        target: notifyArea
        property: "x"
        duration: 200
        from: notifyArea.x
        to: notifyArea.width
        easing.type: Easing.InOutQuad
        onStopped: {
            if (groupedCount > 1) {
                notifyArea.groupRemoveRequested()
            } else if (notification) {
                if (notification.close) {
                    notification.close()
                } else {
                    notification.removeRequested()
                }
            }
        }
    }

    NumberAnimation {
        id: slideReverseAnimation
        target: notifyArea
        property: "x"
        duration: 200
        from: notifyArea.x
        to: -notifyArea.width
        easing.type: Easing.InOutQuad
        onStopped: {
            if (groupedCount > 1) {
                notifyArea.groupRemoveRequested()
            } else if (notification) {
                if (notification.close) {
                    notification.close()
                } else {
                    notification.removeRequested()
                }
            }
        }
    }

    NumberAnimation {
        id: slideBackAnimation
        target: notifyArea
        property: "x"
        duration: 200
        from: notifyArea.x
        to: 0
        easing.type: Easing.InOutQuad
    }

    Rectangle {
        id: card
        width: parent.width
        height: contentColumn.y + contentColumn.height + Theme.itemSpacingMedium
        radius: Theme.dp(28)
        color: Theme.fillColor
        opacity: notifyMouseArea.pressed ? 0.45 : 0.28
    }

    Rectangle {
        id: iconMask
        width: Theme.itemHeightLarge
        height: width
        radius: width * 0.35
        color: Theme.textColor
        opacity: 0.12
        anchors {
            left: card.left
            leftMargin: Theme.itemSpacingMedium
            verticalCenter: card.verticalCenter
        }
    }

    Image {
        id: appIconImage
        anchors.fill: iconMask
        anchors.margins: 0
        fillMode: Image.PreserveAspectCrop
        smooth: true
        asynchronous: true
        source: notification ? NotificationImage.notificationImage(notification.hints["image-path"], notification.appIcon) : ""
        visible: false

        onStatusChanged: {
            if (appIconImage.status == Image.Error) {
                appIconImage.source = NotificationImage.defaultIcon
            }
        }
    }

    Rectangle {
        id: iconClip
        anchors.fill: iconMask
        radius: iconMask.radius
        color: "transparent"
        clip: true

        Image {
            anchors.fill: parent
            fillMode: Image.PreserveAspectCrop
            smooth: true
            asynchronous: true
            source: appIconImage.source
            visible: appIconImage.status === Image.Ready
        }
    }

    NemoIcon {
        anchors.centerIn: iconMask
        width: iconMask.width * 0.45
        height: width
        source: "image://theme/application-x-executable"
        color: Theme.textColor
        visible: appIconImage.status !== Image.Ready
    }

    Column {
        id: contentColumn
        anchors {
            left: iconMask.right
            leftMargin: Theme.itemSpacingMedium
            right: chevronArea.left
            rightMargin: chevronArea.visible ? Theme.itemSpacingSmall : Theme.itemSpacingMedium
            top: card.top
            topMargin: Theme.itemSpacingMedium
        }
        spacing: Theme.itemSpacingExtraSmall

        Row {
            width: parent.width
            spacing: Theme.itemSpacingSmall

            Label {
                id: appSummary
                width: Math.min(implicitWidth, parent.width - appTimestamp.implicitWidth - Theme.itemSpacingSmall)
                text: notification ? (notification.appName || "") : ""
                color: Theme.textColor
                font.pixelSize: Theme.fontSizeMedium
                font.bold: true
                elide: Text.ElideRight
                maximumLineCount: 1
            }

            Label {
                id: appTimestamp
                text: timeText
                color: Theme.textColor
                opacity: 0.65
                font.pixelSize: Theme.fontSizeTiny
            }
        }

        Label {
            id: appBody
            width: parent.width
            text: notification ? (notification.summary || notification.previewSummary || notification.body || notification.previewBody || "") : ""
            color: Theme.textColor
            opacity: 0.8
            font.pixelSize: Theme.fontSizeSmall
            elide: Text.ElideRight
            maximumLineCount: 1
            visible: text.length > 0
        }

        ProgressBar {
            id: progressBar
            width: parent.width
            height: Theme.itemHeightExtraSmall / 3
            value: progressValue
            visible: hasProgress
            indeterminate: progressValue === -1
        }

        Row {
            id: actionsRow
            width: parent.width
            spacing: Theme.itemSpacingSmall
            visible: remoteActions.length > 0 && !groupedCount

            Repeater {
                model: remoteActions
                delegate: Rectangle {
                    objectName: "actionButton"
                    radius: height / 2
                    color: Qt.alpha(Theme.textColor, actionMouse.pressed ? 0.25 : 0.12)
                    width: actionLabel.implicitWidth + Theme.itemSpacingMedium * 2
                    height: Theme.itemHeightExtraSmall

                    Label {
                        id: actionLabel
                        anchors.centerIn: parent
                        text: (modelData && (modelData.displayName || modelData.text || modelData.name)) || qsTr("Open")
                        color: Theme.textColor
                        font.pixelSize: Theme.fontSizeTiny
                    }

                    MouseArea {
                        id: actionMouse
                        anchors.fill: parent
                        onClicked: {
                            if (notification && modelData) {
                                dbus.invokeRemoteAction(modelData)
                            }
                        }
                    }
                }
            }
        }
    }

    Item {
        id: chevronArea
        width: (groupedCount > 1 || remoteActions.length > 0 || hasProgress) ? Theme.itemHeightExtraSmall : 0
        height: parent.height
        visible: groupedCount > 1 || remoteActions.length > 0 || hasProgress
        anchors {
            right: card.right
            rightMargin: visible ? Theme.itemSpacingMedium : 0
            verticalCenter: card.verticalCenter
        }

        Label {
            anchors.centerIn: parent
            text: groupedCount > 1 ? (groupExpanded ? "‹" : String(groupedCount)) : "›"
            rotation: groupedCount > 1 ? (groupExpanded ? 90 : 0) : 90
            color: Theme.textColor
            opacity: 0.7
            font.pixelSize: groupedCount > 1 && !groupExpanded ? Theme.fontSizeSmall : Theme.fontSizeLarge
            font.bold: groupedCount > 1 && !groupExpanded
        }

        MouseArea {
            anchors.fill: parent
            enabled: showGroupHeader || groupedCount > 1
            onClicked: {
                notifyArea.groupToggleRequested()
            }
        }
    }

    Connections {
        target: Lipstick.compositor
        function onDisplayOn() {
            updateTimeTimer.start()
        }

        function onDisplayOff() {
            updateTimeTimer.stop()
        }
    }

    Timer {
        id: updateTimeTimer
        repeat: true
        interval: 1000
        running: true
        onTriggered: {
            refreshTimestamp()
        }
    }

    onDisplayTimestampChanged: refreshTimestamp()

    Component.onCompleted: {
        refreshTimestamp()
    }
}
