/****************************************************************************************
**
** Copyright (C) 2021-2025 Chupligin Sergey <neochapay@gmail.com>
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
import Nemo.Notifications 1.0

import Amber.Mpris

import org.nemomobile.lipstick
import org.nemomobile.devicelock

import Nemo.Configuration

import "notifications"
import "lockscreen"

Item {
    id: lockScreen
    anchors.fill: parent

    Image{
        id: backgroundImage
        source: lockScreenWallpaper.value
        fillMode: Image.PreserveAspectCrop
        width: lockScreen.width
        height: lockScreen.height
        x: 0
        y: 0
        z: -1
    }

    property bool displayOn
    clip: true

    ConfigurationValue {
        id: differentWallpaper
        key: "/home/glacier/differentWallpaper"
        defaultValue: true
    }

    ConfigurationValue{
        id: lockScreenWallpaper
        key: (differentWallpaper.value == true) ? "/home/glacier/lockScreen/wallpaperImage" : "/home/glacier/homeScreen/wallpaperImage"
        defaultValue: "/usr/share/glacier-home/qml/images/graphics-wallpaper-home.jpg"
    }

    ConfigurationValue{
        id: showNotifiBody
        key: "/home/glacier/lockScreen/showNotifiBody"
        defaultValue: false
    }

    /**
     * openingState should be a value between 0 and 1, where 0 means
     * the lockscreen is "down" (obscures the view) and 1 means the
     * lockscreen is "up" (not visible).
     **/
    property real openingState: backgroundImage.y / -height
    visible: openingState < 1
    onHeightChanged: {
        if (mouseArea.fingerDown)
            return // we'll fix this up on touch release via the animations

        if (snapOpenAnimation.running) {
            snapOpenAnimation.to = -height
        } else if (!snapClosedAnimation.running && !LipstickSettings.lockscreenVisible) {
            y = -height
        }
    }

    function snapPosition() {
        if (LipstickSettings.lockscreenVisible) {
            snapOpenAnimation.stop()
            snapClosedAnimation.start()
        } else {
            snapClosedAnimation.stop()
            snapOpenAnimation.start()
        }
    }

    function cancelSnap() {
        snapClosedAnimation.stop()
        snapOpenAnimation.stop()
    }

    Connections {
        target: LipstickSettings
        function onLockscreenVisibleChanged(visible) {
            snapPosition()
            if (LipstickSettings.lockscreenVisible && displayOn) {
                displayOffTimer.restart()
            }
        }
    }

    SequentialAnimation {
        id: snapCodePadAnimation

        property alias valueTo: codePadAnimation.to

        NumberAnimation {
            id: codePadAnimation
            target: codePad
            property: "x"
            duration: 200
            easing.type: Easing.OutQuint
        }
    }


    PropertyAnimation {
        id: snapClosedAnimation
        target: backgroundImage
        property: "y"
        to: 0
        easing.type: Easing.OutBounce
        duration: 400
    }

    PropertyAnimation {
        id: snapOpenAnimation
        target: backgroundImage
        property: "y"
        to: -height
        easing.type: Easing.OutExpo
        duration: 400
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent

        property int pressY: 0
        property bool fingerDown

        property bool locked: DeviceLock.state >= DeviceLock.Locked && DeviceLock.state < DeviceLock.Undefined && DeviceLock.automaticLocking >=0

        onPressed: {
            pressY = mouseY
            if(!locked) {
                fingerDown = true
                cancelSnap()
            }
        }

        onPositionChanged: {
            var delta = pressY - mouseY
            if(!locked) {
                if (backgroundImage.y - delta > 0) {
                    return
                }
                backgroundImage.y = -delta
            } else {
                var backOpacity = 0.75*(Math.abs(mouseY - pressY)/lockScreen.height*3);
                if(backOpacity > 0.75) {
                    backOpacity = 0.75
                }
                numpadBackgroundGradient.opacity = backOpacity;
            }
        }

        onReleased: {
            pressY = 0
            if(!locked) {
                displayOffTimer.restart()
                // The same distance in portrait and landscape
                if(backgroundImage.y < -(Math.min(lockScreen.width, lockScreen.height)/3)) {
                    unlockAnimation.start()
                } else {
                    lockScreen.snapPosition()
                }
            } else {
                if(numpadBackgroundGradient.opacity < 0.75) {
                    numpadBackgroundGradient.opacity = 0
                    codePad.visible = false
                } else {
                    codePad.visible = true
                }
            }
        }
    }

    SequentialAnimation {
        id: unlockAnimation
        property alias valueTo: unlockNumAnimation.to
        property alias setProperty: unlockNumAnimation.property


        NumberAnimation {
            id: unlockNumAnimation
            target: backgroundImage
            property: "y"
            to: -height
            duration: 250
            easing.type: Easing.OutQuint
        }

        onStopped: {
            LipstickSettings.lockscreenVisible = false
        }
    }
    Connections {
        target:Lipstick.compositor
        function onDisplayOff() {
            displayOn = false
            displayOffTimer.stop()
            codePad.visible = false
        }

        function onDisplayOn() {
            displayOn = true
            displayOffTimer.stop()
        }
    }

    Timer {
        id:displayOffTimer
        interval: 7000
        onRunningChanged: {
            if(running && !displayOn) {
                stop()
            }
        }
        onTriggered: {
            if(displayOn && LipstickSettings.lockscreenVisible && !Lipstick.compositor.gestureOnGoing && !codePad.visible) {
                LipstickSettings.lockscreenVisible = true
                Lipstick.compositor.setDisplayOff()
            }
        }
    }

    Rectangle{
        id: numpadBackgroundGradient
        width: parent.width
        height: parent.height
        color: Theme.backgroundColor
        opacity: 0


        Behavior on opacity{
            NumberAnimation {
                duration: 200
            }
        }

        Connections {
            target: codePad
            function onVisibleChanged() {
                if (codePad.visible) {
                    numpadBackgroundGradient.opacity = 0.5
                } else {
                    numpadBackgroundGradient.opacity = 0
                }
            }
        }
    }

    LockscreenClock {
        id: lockscreenClock
        anchors {
            top: backgroundImage.top
            horizontalCenter: parent.horizontalCenter
        }
        visible: !codePad.visible
        opacity: 1+backgroundImage.y/(lockScreen.width/15)
        scale: 1-backgroundImage.y/(lockScreen.width/4)
    }

    OperatorLine {
        id: operatorLine

        anchors{
            top: lockscreenClock.bottom
            bottomMargin: -Theme.itemSpacingHuge
            horizontalCenter: parent.horizontalCenter
        }
    }

    Item{
        id: mediaControlsItem
        visible: !codePad.visible
        width: parent.width
        height: visible ? Theme.itemHeightHuge*2 : 0

        MprisController {
            id: mprisController
        }

        anchors{
            top: operatorLine.bottom
            bottomMargin: -Theme.itemSpacingHuge
            horizontalCenter: parent.horizontalCenter
        }

        Loader{
            id: mediaControlsLoader
            active: mprisController.availableServices.length > 0
            Component.onCompleted: setSource("lockscreen/MediaControls.qml", { "mprisController": mprisController, "parent": mediaControlsItem})
        }
    }

    DeviceLockUI {
        id: codePad
        visible: false

        anchors{
            bottom: parent.bottom
            bottomMargin: Theme.itemSpacingHuge
            horizontalCenter: parent.horizontalCenter
        }

        authenticationInput: DeviceLockAuthenticationInput {
            readonly property bool unlocking: registered && DeviceLock.state >= DeviceLock.Locked && DeviceLock.state < DeviceLock.Undefined

            registered: LipstickSettings.lockscreenVisible === true
            active: LipstickSettings.lockscreenVisible === true

            onUnlockingChanged: {
                if (unlocking) {
                    DeviceLock.unlock()
                } else {
                    DeviceLock.cancel()
                }
            }

            onAuthenticationEnded: {
                if(confirmed) {
                    unlockAnimationHelper(mouseArea.gesture)
                }
            }

            function unlockAnimationHelper(gesture) {
                if(gesture == "left") {
                    unlockAnimation.setProperty = "x"
                    unlockAnimation.valueTo = -width
                    unlockAnimation.start()
                }
                if(gesture == "right") {
                    unlockAnimation.setProperty = "x"
                    unlockAnimation.valueTo = width
                    unlockAnimation.start()
                }
            }
        }

        onAuthOK: unlockAnimation.start()
    }

    Column {
        id: lockscreenNotificationColumn
        width: parent.width
        visible: !codePad.visible

        anchors {
            bottom: backgroundImage.bottom
            bottomMargin: Theme.itemSpacingHuge
            left: backgroundImage.left
            leftMargin: Theme.itemSpacingSmall
            right: backgroundImage.right
            rightMargin: Theme.itemSpacingSmall
        }

        move: Transition {
            NumberAnimation { properties: "y"; duration: 400 }
        }

        spacing: Theme.itemSpacingLarge

        property var expandedGroups: ({})
        property var notificationGroups: []

        function groupKeyForNotification(n) {
            if (!n) {
                return "unknown"
            }
            return String(n.appName || n.desktopEntry || "unknown")
        }

        Component.onCompleted: rebuildNotificationGroups()

        function removeNotificationGroup(group) {
            if (!group || !group.indices) {
                return
            }
            var indices = group.indices.slice().sort(function(a, b) { return b - a })
            for (var i = 0; i < indices.length; i++) {
                var idx = indices[i]
                var scanItem = groupScanRepeater.itemAt(idx)
                var n = scanItem && scanItem.notificationObject ? scanItem.notificationObject : (typeof notifmodel.get === "function" ? notifmodel.get(idx) : null)
                if (n && n.close) {
                    n.close()
                } else if (n && n.removeRequested) {
                    n.removeRequested()
                }
            }
        }

        function rebuildNotificationGroups() {
            var groups = []
            var map = {}
            var count = groupScanRepeater.count
            for (var i = 0; i < count; i++) {
                var key = "unknown"
                var scanItem = groupScanRepeater.itemAt(i)
                if (scanItem) {
                    key = scanItem.groupKey
                } else if (typeof notifmodel.get === "function") {
                    var n = notifmodel.get(i)
                    if (n) {
                        key = groupKeyForNotification(n)
                    }
                }
                if (!map.hasOwnProperty(key)) {
                    var group = { key: key, count: 0, indices: [] }
                    map[key] = group
                    groups.push(group)
                }
                map[key].count++
                map[key].indices.push(i)
            }
            notificationGroups = groups
        }

        NotificationListModel {
            id: notifmodel
        }

        Connections {
            target: notifmodel
            function onRowsInserted() { lockscreenNotificationColumn.rebuildNotificationGroups() }
            function onRowsRemoved() { lockscreenNotificationColumn.rebuildNotificationGroups() }
            function onModelReset() { lockscreenNotificationColumn.rebuildNotificationGroups() }
            function onLayoutChanged() { lockscreenNotificationColumn.rebuildNotificationGroups() }
        }

        Repeater {
            id: groupScanRepeater
            model: notifmodel
            delegate: Item {
                visible: false
                width: 0
                height: 0
                property var notificationObject: modelData
                property string groupKey: modelData ? String(modelData.appName || modelData.desktopEntry || "unknown") : "unknown"
                property var groupTimestamp: modelData ? modelData.timestamp : null
            }
            onCountChanged: lockscreenNotificationColumn.rebuildNotificationGroups()
            onItemAdded: lockscreenNotificationColumn.rebuildNotificationGroups()
            onItemRemoved: lockscreenNotificationColumn.rebuildNotificationGroups()
        }

        Repeater {
            model: lockscreenNotificationColumn.notificationGroups.length
            delegate: Item {
                id: groupDelegate
                width: lockscreenNotificationColumn.width
                property var group: lockscreenNotificationColumn.notificationGroups[index] ? lockscreenNotificationColumn.notificationGroups[index] : null
                property string groupKey: group ? String(group.key) : ""
                property bool expanded: lockscreenNotificationColumn.expandedGroups[groupKey] === true
                property bool stacked: group && group.count > 2 && !expanded
                property int itemCount: group && group.count ? group.count : 0
                property real stackOffset: stacked ? Theme.itemSpacingSmall : 0
                property var indices: group && group.indices ? group.indices : []
                property var latestTimestamp: {
                    var latest = null
                    for (var i = 0; i < indices.length; i++) {
                        var it = groupScanRepeater.itemAt(indices[i])
                        if (it && it.groupTimestamp) {
                            if (!latest || it.groupTimestamp > latest) {
                                latest = it.groupTimestamp
                            }
                        }
                    }
                    return latest
                }

                onExpandedChanged: {
                    if (expanded && itemCount > 2) {
                        collapseTimer.restart()
                    }
                }

                function isInGroup(idx) {
                    return indices.indexOf(idx) !== -1
                }
                function isFirstInGroup(idx) {
                    return indices.length > 0 && indices[0] === idx
                }

                height: groupColumn.height + (stacked ? stackOffset * 2 : 0)

                Behavior on height {
                    NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
                }

                Rectangle {
                    visible: opacity > 0.01
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: groupColumn.y + stackOffset * 2
                    width: groupColumn.width - Theme.itemSpacingLarge
                    height: Theme.itemHeightLarge
                    radius: height / 2
                    color: Theme.fillColor
                    opacity: stacked ? 0.2 : 0.0
                    Behavior on opacity { NumberAnimation { duration: 150 } }
                    Behavior on y { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                }

                Rectangle {
                    visible: opacity > 0.01
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: groupColumn.y + stackOffset
                    width: groupColumn.width - Theme.itemSpacingMedium
                    height: Theme.itemHeightLarge
                    radius: height / 2
                    color: Theme.fillColor
                    opacity: stacked ? 0.3 : 0.0
                    Behavior on opacity { NumberAnimation { duration: 150 } }
                    Behavior on y { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                }

                Column {
                    id: groupColumn
                    width: parent.width
                    spacing: Theme.itemSpacingSmall

                    Repeater {
                        model: notifmodel
                        delegate: Item {
                            width: groupColumn.width
                            property bool inGroup: groupDelegate.isInGroup(index)
                            property bool shown: inGroup && (!groupDelegate.stacked || groupDelegate.isFirstInGroup(index))
                            visible: height > 0
                            height: shown ? notifItemDelegate.height + Theme.itemSpacingExtraSmall : 0
                            opacity: shown ? 1.0 : 0.0
                            clip: true

                            Behavior on height {
                                NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
                            }
                            Behavior on opacity {
                                NumberAnimation { duration: 150; easing.type: Easing.OutCubic }
                            }

                            NotificationItem {
                                id: notifItemDelegate
                                width: parent.width
                                notification: modelData
                                groupedCount: groupDelegate.stacked && groupDelegate.isFirstInGroup(index) ? groupDelegate.itemCount : 0
                                groupExpanded: groupDelegate.expanded
                                showGroupHeader: groupDelegate.expanded && groupDelegate.isFirstInGroup(index) && groupDelegate.itemCount > 2
                                displayTimestamp: groupDelegate.stacked && groupDelegate.isFirstInGroup(index) ? groupDelegate.latestTimestamp : (modelData ? modelData.timestamp : null)
                                onGroupToggleRequested: {
                                    var next = Object.assign({}, lockscreenNotificationColumn.expandedGroups)
                                    next[groupDelegate.groupKey] = !groupDelegate.expanded
                                    lockscreenNotificationColumn.expandedGroups = next
                                }
                                onGroupRemoveRequested: {
                                    lockscreenNotificationColumn.removeNotificationGroup(groupDelegate.group)
                                }
                                onInteracted: {
                                    if (groupDelegate.expanded && groupDelegate.itemCount > 2) {
                                        collapseTimer.restart()
                                    }
                                }
                            }
                        }
                    }
                }

                Timer {
                    id: collapseTimer
                    interval: 3000
                    repeat: false
                    running: groupDelegate.expanded && groupDelegate.itemCount > 2
                    onTriggered: {
                        var next = Object.assign({}, lockscreenNotificationColumn.expandedGroups)
                        next[groupDelegate.groupKey] = false
                        lockscreenNotificationColumn.expandedGroups = next
                    }
                }
            }
        }
    }
}
