/****************************************************************************************
**
** Copyright (C) 2014 Aleksi Suomalainen <suomalainen.aleksi@gmail.com>
** Copyright (C) 2020-2025 Chupligin Sergey <neochapay@gmail.com>
** Copyright (C) 2020 Eetu Kahelin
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
import QtQml.Models
import Nemo
import Nemo.Controls
import Nemo.Time
import Nemo.Configuration
import Nemo.DBus
import org.nemomobile.lipstick
import org.nemomobile.devicelock
import org.nemomobile.statusnotifier
import org.nemomobile.systemsettings
import org.nemomobile.glacier

import "mainscreen"
import "dialogs"
import "volumecontrol"
import "system"

Item {
    id: desktop
    focus: true
    anchors.fill: parent

    ConfigurationValue {
        id: infinityPager
        key: "/home/glacier/homeScreen/infinityPager"
        defaultValue: false
    }

    ConfigurationValue {
        id: forceLocking
        key: "/home/glacier/homeScreen/forceLocking"
        defaultValue: true
    }

    Rectangle{
        id: forceLockingScreen
        anchors.fill: parent
        color: "red"
        z: 9999
        focus: visible

        Label{
            text: qsTr("Device lock by security reason. Lock daemon not started.")
            color: "black"
            anchors.centerIn: parent
        }

        visible: forceLocking.value === true && DeviceLock.state === DeviceLock.Undefined
    }

    // This is used in the favorites page and in the lock screen
    WallClock {
        id: wallClock
        enabled: true
        updateFrequency: WallClock.Minute
    }

    Loader{
        id: geoAgent
    }

    DBusAdaptor {
        id: btDbusAdapter
        service: "org.nemomobile.lipstick"
        path: "/org/nemomobile/lipstick/bluetoothagent"
        iface: "org.nemomobile.lipstick"

        signal pair(string address)
        signal unPair(string address)

        signal connectDevice(string address)

        signal replyToAgentRequest(int requestId, int error, string passkey)

        onPair: bluetoothAgent.pair(address)
        onUnPair: bluetoothAgent.unPair(address)
        onConnectDevice: bluetoothAgent.connectDevice(address)
    }

    //USB mode selector connections
    Connections{
        target: usbModeSelector
        function onWindowVisibleChanged() {
            if(usbModeSelector.windowVisible) {
                usbModedDialog.mustBeShowed = true
            } else {
                usbModedDialog.mustBeShowed = false
            }
        }
    }

    StatusNotifierModel {
        id: statusNotifierModel
    }

    /*Bluetooth section */
    Connections{
        target: bluetoothAgent

        function onShowRequestDialog(btMacAddress, name, code) {
            btRequestConfirmationDialog.deviceCode = code
            btRequestConfirmationDialog.deviceName = name
            btRequestConfirmationDialog.mac = btMacAddress
            btRequestConfirmationDialog.open();
        }
    }

    Connections{
        target: bluetoothObexAgent

        function onShowRequestDialog(deviceName, fileName) {
            btObexRequestConfirmationDialog.deviceName = deviceName
            btObexRequestConfirmationDialog.fileName = fileName
            btObexRequestConfirmationDialog.open()
        }

        function onTransferError() {
            btObexRequestConfirmationDialog.close()
        }

        function onTransferFinished(resultPath) {
            btObexRequestConfirmationDialog.close()
        }
    }

    BtRequestConfirmationDialog{
        id: btRequestConfirmationDialog
    }

    BtObexRequestConfirmationDialog{
        id: btObexRequestConfirmationDialog
    }

    UsbModeDialog{
        id: usbModedDialog
    }

    property alias lockscreen: lockScreen
    property alias switcher: switcher
    property alias statusbar: statusbar

    readonly property int isUiPortrait: Lipstick.compositor.screenOrientation == Qt.PortraitOrientation || Lipstick.compositor.screenOrientation == Qt.InvertedPortraitOrientation

    property alias displayOn: lockScreen.displayOn
    property bool deviceLocked: DeviceLock.state >= DeviceLock.Locked

    // Implements back key navigation

    Keys.onReleased: function(event) {
        if (event.key === Qt.Key_Back) {
            if (pageStack.depth > 1) {
                pageStack.pop();
                event.accepted = true;
            }
        }
    }

    //Todo: Property to set statusbar on top or bottom
    //Also todo: Make this a window?
    Statusbar {
        id: statusbar
        enabled: DeviceLock.state !== DeviceLock.Locked
        opacityStart: notificationShade.stage > 0 ? 1.0 : 0.0
        opacity: (Lipstick.compositor.topmostWindow == Lipstick.compositor.homeWindow || notificationShade.stage > 0) ? 1.0 : (
                                                                                             Lipstick.compositor.gestureArea.active ?
                                                                                                 Lipstick.compositor.gestureArea.progress / (Math.min(Screen.width, Screen.height)) : 0.0)
        NumberAnimation {
            properties: "opacity"
            duration: 200
        }
        z: 201
    }

    GlacierRotation {
        id: glacierRotation
        rotationParent: desktop.parent
    }

    onParentChanged: {
        glacierRotation.rotationParent = desktop.parent
        glacierRotation.rotateRotationParent(orientationCalc())
        glacierRotation.rotateObject(desktop.parent, orientationCalc(), true)
    }

    Component.onCompleted: {
        glacierRotation.rotationParent = desktop.parent
        setLockScreen(true)
        Lipstick.compositor.screenOrientation = orientationCalc()
        glacierRotation.rotateRotationParent(Lipstick.compositor.screenOrientation)
        LipstickSettings.lockScreen(true)

        if(usegeoclue2) {
            geoAgent.source = "system/GeoClue2Agent.qml"
        }
    }

    Connections {
        target: LipstickSettings
        function onLockscreenVisibleChanged(visible) {
            glacierRotation.rotateRotationParent(orientationCalc())
        }
    }

    function setLockScreen(enabled) {
        if (enabled) {
            LipstickSettings.lockScreen(true)
        } else {
            LipstickSettings.lockscreenVisible = false
        }
    }

    ObjectModel {
        id: visualItemsModel

        AppLauncher {
            id: launcher
            width: pager.width
            height: pager.height
            switcher: switcher
        }
        AppSwitcher {
            id: switcher
            width: visible ? pager.width : 0
            height: visible ? pager.height : 0
            visibleInHome: x > -width && x < desktop.width
            launcher: launcher
            wallpaper: wallpaper
            // The infinite pager would show an empty page in place of a hidden switcher
            visible: switcher.runningAppsCount > 0 || infinityPager.value
            onRunningAppsCountChanged: {
                if (runningAppsCount === 0 && pager.item && pager.item.currentIndex === 1) {
                    pager.item.currentIndex = 0
                }
            }
        }
    }


    Component {
        id: infinityPagerView
        Pager {
            id: pager
            enabled: Lipstick.compositor.state != "controlCenter" && notificationShade.stage === 0
            turned: desktop.parent ? desktop.parent.rotation % 180 !== 0 : false
            model: visualItemsModel
            // Initial view should be the AppLauncher
            currentIndex: 0
        }
    }

    Component {
        id: listPagerView
        ListView {
            id: pager
            orientation: ListView.Horizontal
            snapMode: ListView.SnapOneItem
            highlightRangeMode: ListView.StrictlyEnforceRange
            boundsBehavior: Flickable.StopAtBounds

            model: visualItemsModel

            // Initial view should be the AppLauncher
            currentIndex: 0
            interactive: notificationShade.stage === 0
        }
    }

    // pager is created inside backgroundLayer below (so shade can blur it)

    property bool shadeGestureActive: false
    property bool shadeGestureDragging: false
    property real shadeGestureStartHeight: 0

    Connections {
        target: Lipstick.compositor.gestureArea
        function onGestureStarted(gesture) {
            if (!Lipstick.compositor.homeActive) return
            if (gesture === "up" && notificationShade.stage > 0) {
                notificationShade.close()
                return
            }
            if (gesture !== "down") return
            if (!notificationShade.mayOpenOnLockscreen) return
            shadeGestureActive = true
            shadeGestureDragging = false
            shadeGestureStartHeight = notificationShade.stage === 2 ? notificationShade.expandedHeight : (notificationShade.stage === 1 ? notificationShade.compactHeight : 0)
        }
        function onGestureFinished(gesture) {
            if (shadeGestureActive && gesture === "down") {
                if (shadeGestureDragging) {
                    notificationShade.endDrag()
                } else {
                    notificationShade.toggle()
                }
                shadeGestureActive = false
                shadeGestureDragging = false
            }
        }
        function onGestureCanceled() {
            if (shadeGestureActive) {
                if (shadeGestureDragging) {
                    notificationShade.endDrag()
                }
                shadeGestureActive = false
                shadeGestureDragging = false
            }
        }
    }

    Connections {
        target: Lipstick.compositor.gestureArea
        enabled: shadeGestureActive
        function onValueChanged() {
            if (shadeGestureActive && Lipstick.compositor.gestureArea.gesture === "down") {
                var delta = Math.abs(Lipstick.compositor.gestureArea.value)
                if (!shadeGestureDragging && delta > Theme.itemSpacingSmall) {
                    shadeGestureDragging = true
                    var maxStage = notificationShade.stage === 0 ? 1 : 2
                    notificationShade.beginDrag(maxStage)
                }
                if (shadeGestureDragging) {
                    notificationShade.dragTo(shadeGestureStartHeight + delta)
                }
            }
        }
    }

    Item {
        id: backgroundLayer
        anchors.fill: parent

        Wallpaper{
            id: wallpaper
            anchors.fill: parent
            z: -100
        }

        Loader {
            id: pager
            anchors.fill: parent
            sourceComponent: infinityPager.value ? infinityPagerView : listPagerView
        }
    }

    NotificationShade {
        id: notificationShade
        anchors.fill: parent
        z: LipstickSettings.lockscreenVisible ? 204 : 190
    }

    MouseArea {
        id: shadePullArea
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: statusbar.height + Theme.itemSpacingSmall
        z: LipstickSettings.lockscreenVisible ? 205 : 202
        enabled: !LipstickSettings.lockscreenVisible || notificationShade.lockscreenPolicy > 0

        property real pressY: 0
        property real startHeight: 0
        property bool dragging: false

        onPressed: function(mouse) {
            pressY = mouse.y
            startHeight = notificationShade.stage === 2 ? notificationShade.expandedHeight : (notificationShade.stage === 1 ? notificationShade.compactHeight : 0)
            dragging = false
        }

        onPositionChanged: function(mouse) {
            var dy = mouse.y - pressY
            if (!dragging && Math.abs(dy) > Theme.itemSpacingSmall) {
                dragging = true
                notificationShade.beginDrag()
            }
            if (dragging) {
                notificationShade.dragTo(startHeight + dy)
            }
        }

        onReleased: function(mouse) {
            if (dragging) {
                notificationShade.endDrag()
            } else {
                notificationShade.toggle()
            }
        }

        onCanceled: {
            if (dragging) {
                notificationShade.endDrag()
            }
        }
    }

    Lockscreen {
        id: lockScreen
        visible: LipstickSettings.lockscreenVisible

        onVisibleChanged: {
            if(visible) {
                statusbar.opacityStart = 0.0
            }
        }

        width: parent.width
        height: parent.height
        z: 200
    }

    AudioWarningDialog{
        id: audioWarningDialog
    }

    RebootDialog{
        id: rebootDialog
        focus: true
        z: 400
    }

    Connections {
        target: volumeControl
        function onShowAudioWarning() {
            audioWarningDialog.open();
        }
    }

    Connections {
        target: Lipstick.compositor
        function onWindowRemoved(window) {
            desktop.focus = true
        }
        function onDisplayOff() {
            desktop.displayOn = false;
        }
        function onDisplayOn() {
            desktop.displayOn = true;
        }
        function onDisplayAboutToBeOn() {
            wallClock.enabled = false
            wallClock.enabled = true
        }
        function onScreenOrientationChanged(){
            glacierRotation.rotateRotationParent(Lipstick.compositor.screenOrientation)
        }
    }

    function orientationCalc() {
        if (Lipstick.compositor.orientationLock == "portrait") {
            return Qt.PortraitOrientation
        } else if (Lipstick.compositor.orientationLock == "landscape") {
            return Qt.LandscapeOrientation
        } else if (Lipstick.compositor.orientationLock == "portrait-inverted") {
            return Qt.InvertedPortraitOrientation
        } else if (Lipstick.compositor.orientationLock == "landscape-inverted") {
            return Qt.InvertedLandscapeOrientation
        }
        var s = Lipstick.compositor.sensorOrientation
        if (s === Qt.PrimaryOrientation) {
            return nativeOrientation
        }
        return s
    }
}
