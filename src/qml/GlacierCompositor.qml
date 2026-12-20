// Copyright (C) 2013 Jolla Ltd.
// Copyright (C) 2013 John Brooks <john.brooks@dereferenced.net>
// Copyright (C) 2017 Aleksi Suomalainen
// Copyright (C) 2020 Eetu Kahelin
// Copyright (C) 2021-2025 Chupligin Sergey (NeoChapay) <neochapay@gmail.com>
// This file is part of Glacier Home, a nice user experience for touchscreens.
// Permission is hereby granted, free of charge, to any person obtaining a copy
// of this software and associated documentation files (the "Software"), to deal
// in the Software without restriction, including without limitation the rights
// to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
// copies of the Software, and to permit persons to whom the Software is
// furnished to do so, subject to the following conditions:
// The above copyright notice and this permission notice shall be included in
// all copies or substantial portions of the Software.
// THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
// IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
// AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
// LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
// OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
// SOFTWARE.
import QtQuick
import QtQuick.Window
import Nemo
import Nemo.Configuration

import org.nemomobile.lipstick
import org.nemomobile.devicelock

import "compositor"

Item {
    id: root
    anchors.fill: parent
    property bool isShaderUsed: false
    property alias wrapperMystic: mysticWrapper
    property alias applicationLayer: appLayer
    // Qt::WindowType enum has no option for an Input Method window type. This is a magic value
    // used by ubuntumirclient QPA for special clients to request input method windows from Mir.

    property int inputMethodWindowType: 2;

    ConfigurationValue {
        id: windowAnimation
        key: "/home/glacier/homeScreen/windowAnimation"
        defaultValue: true
    }

    ConfigurationValue {
        id: windowedMode
        key: "/home/glacier/windowedMode"
        defaultValue: false
    }

    ConfigurationValue {
        id: shadeOnLockscreen
        key: "/home/glacier/homeScreen/shadeOnLockscreen"
        defaultValue: 1
    }

    Connections {
        target: comp ? comp.quickWindow : null
        function onActiveFocusItemChanged() {
            // Search for the layer of the focus item
            var focusedLayer = comp.activeFocusItem
            while (focusedLayer && focusedLayer.parent !== layersParent)
                focusedLayer = focusedLayer.parent

            // reparent the overlay to the found layer
            overlayLayer.parent = focusedLayer ? focusedLayer : overlayLayer.parent
        }
    }

    Connections {
        target: LipstickSettings
        function onLockscreenVisibleChanged() {
            if (!comp) {
                return
            }
            if (LipstickSettings.lockscreenVisible) {
                // Also when the lock comes without the display going off
                if (comp.appActive && comp.topmostWindow !== comp.topmostAlarmWindow) {
                    comp.setCurrentWindow(comp.topmostWindow)
                }
            } else if (comp.windowAfterUnlock) {
                let w = comp.windowAfterUnlock
                comp.windowAfterUnlock = null
                comp.setCurrentWindow(w)
            }
        }
    }

    Connections{
        target: mceConnect
        function onRebootDialogVisibleChanged() {
            if(mceConnect.rebootDialogVisible) {
                comp.hideAllWindows()
            }
        }
    }

    Item {
        id: layersParent
        anchors.fill: parent

        Item {
            id: homeLayer
            z: comp ? comp.homeActive ? 4 : 1 : -1
            anchors.fill: parent
            // Don't render the home screen under a fullscreen app; the swipe home gesture fades the app over it.
            visible: !comp || !comp.appActive || gestureArea.active || windowedMode.value
        }

        Item {
            id: appLayer
            z: 2

            width: parent.width
            height: parent.height
            visible: comp ? comp.appActive && !LipstickSettings.lockscreenVisible : false
        }

        Rectangle {
            id: resizeBorder
            color: "transparent"
            border.width: 2
            border.color: Theme.accentColor
            visible: false
            z: 3
        }

        Item {
            id: windowedLayer
            z: 4
            property Item activeWindow: null
        }

        Item {
            id: statusbarLayer
            z: 3
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            height: Theme.itemHeightSmall
            visible: {
                if (!comp || !comp.appActive) return false
                var topmost = comp.topmostWindow
                if (topmost && topmost.fullscreen === true) return false
                return true
            }

            Statusbar {
                id: statusbarItem
                anchors.fill: parent
                opacityStart: 1.0
                opacity: 1.0
            }
        }

        Item {
            id: overlayLayer
            z: 5
            // Also on the home screen: the search field needs the on-screen keyboard
            visible: comp ? comp.appActive || !LipstickSettings.lockscreenVisible : false
        }

        Item {
            id: shadeBlurOverlay
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            height: comp ? comp.shadePanelHeight : 0
            visible: height > 0 && comp && comp.appActive
            z: 3
            clip: true

            ShaderEffectSource {
                id: compBlurSource
                sourceItem: appLayer
                sourceRect: Qt.rect(0, 0, shadeBlurOverlay.width, shadeBlurOverlay.height)
                smooth: true
                visible: false
                hideSource: false
                live: shadeBlurOverlay.visible
                textureSize: Qt.size(Math.max(1, Math.round(shadeBlurOverlay.width / 12)), Math.max(1, Math.round(shadeBlurOverlay.height / 12)))
            }

            ShaderEffectSource {
                anchors.fill: parent
                sourceItem: compBlurSource
                smooth: true
                live: shadeBlurOverlay.visible
                hideSource: false
            }

            Rectangle {
                anchors.fill: parent
                color: Qt.rgba(0.05, 0.05, 0.07, 0.30)
            }
        }

        Item {
            id: notificationLayer
            z: 6
        }
        Item {
            id: alarmsLayer
            // Above the home screen and its lock screen
            z: 6
        }
    }

    ScreenGestureArea {
        id: gestureArea
        z: 7
        anchors.fill: parent

        property real swipeThreshold: 0.15*Math.min(Screen.width, Screen.height)
        property real lockThreshold: 0.25*Math.min(Screen.width, Screen.height)
        property int lockscreenX
        property int lockscreenY
        enabled: DeviceLock.state != DeviceLock.Locked

        onPositionChanged: function(gesture){
            if (root.appActive && diagonal && gestureArea.progress >= swipeThreshold) {
                if (diagonal == "left") {
                    resizeBorder.x = mouseX
                    resizeBorder.y = mouseY
                    resizeBorder.width = width - mouseX
                    resizeBorder.height = height - mouseY
                } else {
                    resizeBorder.x = 0
                    resizeBorder.y = mouseY
                    resizeBorder.width = mouseX
                    resizeBorder.height = height - mouseY
                }
                resizeBorder.visible = true
//                console.log("performing diagonal gesture:", resizeBorder.x, resizeBorder.y, resizeBorder.width, resizeBorder.height, diagonal)
            }
            if (comp.appActive) {
                comp.topmostWindow.opacity = 1.0 - gestureArea.progress / (Math.min(Screen.width, Screen.height))
            }

            comp.lastClick = null
        }

        onGestureStarted: function(gesture) {
            swipeAnimation.stop()
            cancelAnimation.stop()
            lockAnimation.stop()
            comp.gestureOnGoing = true
            if (comp.appActive && !diagonal) {
                state = "swipe"
            }
        }

        onGestureFinished: function(gesture) {
            resizeBorder.visible = false
            if (comp.appActive) {
                if (diagonal && gestureArea.progress >= swipeThreshold) {
//                    console.log("finished diagonal gesture:", mouseX, mouseY)
                    comp.topmostWindow.window.userData.x = resizeBorder.x
                    comp.topmostWindow.window.userData.y = resizeBorder.y
                    comp.topmostWindow.window.resize(Qt.size(resizeBorder.width, resizeBorder.height))
                    comp.topmostWindow.parent = windowedLayer
                    comp.topmostWindow = comp.homeWindow
                    comp.topmostApplicationWindow = null
                    comp.clearKeyboardFocus()
                } else if (gestureArea.progress >= swipeThreshold) {
                    swipeAnimation.valueTo = inverted ? -max : max
                    swipeAnimation.start()
                    if (gesture == "up") {
                        Lipstick.compositor.closeClientForWindowId(comp.topmostWindow.window.windowId)
                    }
                } else {
                    comp.topmostWindow.opacity = 1.0
                    cancelAnimation.start()
                }
            } else if (comp.homeActive){
                if (LipstickSettings.lockscreenVisible === true) {
                    if (gestureArea.progress >= lockThreshold) {
                        if (gesture == "down" && shadeOnLockscreen.value !== 0) {
                            // Shade handles this gesture on lockscreen
                            cancelAnimation.start()
                        } else {
                            lockAnimation.start()

                            if (gesture == "down") {
                                // swipe down on lockscreen to turn off display
                                LipstickSettings.lockScreen(true)
                                comp.setDisplayOff()
                            } else if (gesture == "up" && DeviceLock.state !== DeviceLock.Locked) {
                                // Unlocks if no security code required
                                LipstickSettings.lockscreenVisible = false
                            }
                        }
                    } else {
                        cancelAnimation.start()
                    }
                } else {
                    // Home active, no lockscreen: home handles downward gesture (notification shade)
                    cancelAnimation.start()
                }
            }

            comp.gestureOnGoing = false
        }
        // States are for the animations that follow your finger during swipes
        states: [
            State {
                name: "swipe"
                when: DeviceLock.state != DeviceLock.Locked
                PropertyChanges {
                    target: gestureArea
                    delayReset: true
                }

                PropertyChanges {
                    target: comp ? comp.topmostAlarmWindow == null ? appLayer : alarmsLayer : alarmsLayer
                    x: gestureArea.horizontal ? gestureArea.value : 0
                    y: gestureArea.horizontal ? 0 : gestureArea.value
                }
            },
            State {
                name: "lock"
                when: LipstickSettings.lockscreenVisible === true
                PropertyChanges {
                    target: gestureArea
                    delayReset: true
                }
            }
        ]

        SequentialAnimation {
            id: cancelAnimation

            NumberAnimation {
                target: gestureArea
                property: "value"
                to: 0
                duration: 200
                easing.type: Easing.OutQuint
            }

            PropertyAction {
                target: gestureArea
                property: "state"
                value: ""
            }
        }

        SequentialAnimation {
            id: lockAnimation
            property alias valueTo: valueAnimationLock.to

            SmoothedAnimation {
                id: valueAnimationLock
                property: "x"
                easing.type: Easing.OutQuint
            }

            ScriptAction {
                script: if (LipstickSettings.lockscreenVisible === true) {
                    LipstickSettings.lockScreen(true)
                } else {
                    LipstickSettings.lockscreenVisible = false
                }
            }

            PropertyAction {
                target: gestureArea
                property: "state"
                value: ""
            }
        }

        SequentialAnimation {
            id: swipeAnimation

            property alias valueTo: valueAnimation.to

            ParallelAnimation {
                NumberAnimation {
                    id: valueAnimation
                    target: gestureArea
                    property: "value"
                    duration: 200
                    easing.type: Easing.OutQuint
                }
                NumberAnimation {
                    id: wOpacityAnimation
                    target: comp ? comp.topmostWindow : null
                    property: "opacity"
                    to: 0
                    duration: 200
                    easing.type: Easing.OutQuint
                }
            }

            ScriptAction {
                script: {
                    comp.topmostWindow.opacity = 1.0
                    comp.setCurrentWindow(comp.homeWindow)
                }
            }

            PropertyAction {
                target: gestureArea
                property: "state"
                value: ""
            }
        }
    }

    ConfigurationValue {
        id: orientationLockSetting
        key: "/lipstick/orientationLock"
        defaultValue: "dynamic"
    }

    RotateButton {
        z: 8
        enabled: !LipstickSettings.lockscreenVisible
        opacity: enabled ? 1 : 0
        orientationLock: orientationLockSetting.value
        sensorOrientation: comp ? comp.sensorOrientation : Qt.PrimaryOrientation
        deviceAngle: comp && comp.sensorOrientation !== Qt.PrimaryOrientation
                     ? Screen.angleBetween(comp.sensorOrientation, Screen.primaryOrientation) : 0
        onLockRequested: lock => orientationLockSetting.value = lock
    }

    Component {
        id: windowWrapper
        WindowWrapperBase {
            id: appWrapper
            WindowRotation {
                window: appWrapper.window
                screenAngle: comp ? Screen.angleBetween(comp.screenOrientation, Screen.primaryOrientation) : 0
                active: comp ? comp.topmostWindow === appWrapper && appLayer.visible : false
            }
        }
    }

    Component {
        id: alphaWrapper
        WindowWrapperBase {
            id: overlayWrapper
            // The keyboard keeps the portrait size and stands on the lower edge of an app window that the home screen
            // rotates. In an app that rotates itself Maliit turns the keys, and contentRotation of the app is 0.
            readonly property int appRotation: comp && comp.appActive && comp.topmostWindow.window
                                               ? comp.topmostWindow.window.contentRotation : 0
            rotation: appRotation
            x: appRotation === 90 ? (height - width) / 2
                                  : appRotation === 270 ? root.width - (height + width) / 2 : 0
        }
    }

    Component {
        id: mysticWrapper
        WindowWrapperMystic {
            id: innerMystic
        }
    }

    Compositor {
        id: comp
        property Item homeWindow
        // Set to the item of the current topmost window
        property Item topmostWindow

        property bool gestureOnGoing

        // True if the home window is the topmost window
        homeActive: topmostWindow == comp.homeWindow
        property bool appActive: !homeActive
        // Lipstick reports the process of this window to mce; with an app on top mce does not
        // treat the Esc key as the power key
        topmostWindowId: appActive && topmostWindow && topmostWindow.window ? topmostWindow.window.windowId : 0

        // The application window that was most recently topmost
        property Item topmostApplicationWindow
        property Item topmostAlarmWindow: null
        // A window that came forward while the lock screen was visible; shown after unlocking
        property Item windowAfterUnlock: null

        property Item gestureArea: gestureArea
        property real shadePanelHeight: 0
        property var lastClick: []

        function setClickCoordinate(coord) {
            lastClick = [ coord.x , coord.y ]
        }

        // The Maliit keyboard; the Qt 6 build of maliit-framework may name its server maliit6-server
        function isInputMethodWindow(window) {
            return window.title === "maliit-server" || window.title === "maliit6-server"
        }

        // Lipstick gives Wayland windows no category, so the alarm is known by its app id
        function isAlarmWindow(window) {
            return window.category === "alarm" || window.appId === "glacier-alarm-listener"
        }

        function windowToFront(winId) {
            var o = comp.windowForId(winId)
            var window = null
            var wi = null
            if (o) {
                window = o.userData
            }
            if (window == null) {
                window = homeWindow
            }

            setCurrentWindow(window)

        }

        function setCurrentWindow(w, skipAnimation) {
            if (w == null || !w.window)
                w = homeWindow
            
            if (isInputMethodWindow(w.window))
                return

            // The lock screen is part of the home window: an app on top of it would leave nothing to draw and no way
            // to unlock. Only an alarm may cover the lock screen.
            if (LipstickSettings.lockscreenVisible && w !== homeWindow && w !== topmostAlarmWindow) {
                windowAfterUnlock = w
                w = homeWindow
            }

            topmostWindow = w

            if (topmostWindow == homeWindow || topmostWindow == null) {
                comp.clearKeyboardFocus()
            } else {
                // An alarm stays visible until it is dismissed
                if (topmostApplicationWindow && topmostApplicationWindow !== topmostAlarmWindow) {
                    topmostApplicationWindow.visible = false
                }
                topmostApplicationWindow = topmostWindow
                topmostApplicationWindow.visible = true
                if (!skipAnimation && windowAnimation.value) {
                    topmostApplicationWindow.animateIn()
                    lastClick = null
                }
                if (w.window) w.window.takeFocus()
            }
        }

        onSensorOrientationChanged: recalcOrientation()
        onOrientationLockChanged: recalcOrientation()

        onDisplayOff: function() {
            if (comp.topmostAlarmWindow == null) {
                setCurrentWindow(comp.homeWindow)
            }
            lastClick = null
        }

        onWindowAdded: function(window){
            console.log("Compositor: Window added \"" + window.title + "\""
                        + " category: " + window.category)

            var isHomeWindow = window.isInProcess && comp.homeWindow == null
                    && window.title === "Home"
            var isDialogWindow = window.category === "dialog"
            var isNotificationWindow = window.category == "notification"
            var isOverlayWindow = window.category == "overlay" || isInputMethodWindow(window)
            var isAlarm = isAlarmWindow(window)
            var parent = null
            if (window.category == "cover" || window.title == "_CoverWindow") {
                window.visible = false
                return
            }
            if (isHomeWindow) {
                parent = homeLayer
            } else if (isNotificationWindow) {
                parent = notificationLayer
            } else if (isOverlayWindow) {
                parent = overlayLayer
            } else if (isAlarm) {
                window.resize(Qt.size(root.width, root.height))
                parent = alarmsLayer
            } else {
                // If not windowed mode make app fullscreen
                if(windowedMode.value === false) {
                    if (window.fullscreen === true) {
                        window.resize(Qt.size(root.width, root.height))
                    } else {
                        var statusBarHeight = Theme.itemHeightSmall
                        window.y = statusBarHeight
                        window.resize(Qt.size(root.width, root.height - statusBarHeight))
                    }
                }

                parent = appLayer
            }

            var w
            if (isOverlayWindow) {
                console.debug("Have overlay")
                w = alphaWrapper.createObject(parent, {
                                                  window: window
                                              })

                console.log("owerlay height: " + window.height)
            }
            else {
                w = windowWrapper.createObject(parent, {
                                                   window: window
                                               })
            }

            window.userData = w

            if (isHomeWindow) {
                comp.homeWindow = w
                setCurrentWindow(homeWindow)
            } else if (isNotificationWindow || isOverlayWindow) {
            } else if (isDialogWindow) {
                setCurrentWindow(window)
            } else if (isAlarm) {
                comp.topmostAlarmWindow = w
                setCurrentWindow(w)
            } else {
                if (!comp.topmostAlarmWindow) {
                    parent=appLayer
                    w = isShaderUsed ? mysticWrapper.createObject(parent, {
                                                                      window: window
                                                                  }) : w
                    window.userData = w
                    setCurrentWindow(w)
                }
            }

            lastClick = null
        }

        onWindowRaised: function(window) {
            console.log("Compositor: Raising window: " + window.title
                        + " category: " + window.category)
            windowToFront(window.windowId)
        }

        onWindowRemoved: function(window) {
            console.log("Compositor: Window removed \"" + window.title + "\""
                        + " category: " + window.category)
            var w = window.userData
            if (w && comp.windowAfterUnlock == w) {
                comp.windowAfterUnlock = null
            }
            if (w && comp.topmostAlarmWindow == w) {
                comp.topmostAlarmWindow = null
                setCurrentWindow(comp.homeWindow)
            }
            if (comp.topmostWindow == w)
                setCurrentWindow(comp.homeWindow)

            if (window.userData)
                window.userData.destroy()
        }

        screenOrientation: {
            switch(orientationLock) {
            case "portrait":
                return Qt.PortraitOrientation
            case "portrait-inverted":
                return Qt.InvertedPortraitOrientation
            case "landscape":
                return Qt.LandscapeOrientation
            case "landscape-inverted":
                return Qt.InvertedLandscapeOrientation
            default:
                return orientationFromSensor()
            }
        }

        // A device without an orientation sensor reports Qt.PrimaryOrientation, which is neither portrait nor landscape
        function orientationFromSensor() {
            return sensorOrientation === Qt.PrimaryOrientation ? Screen.primaryOrientation : sensorOrientation
        }

        function recalcOrientation() {
            switch(orientationLock) {
            case "portrait":
                comp.screenOrientation = Qt.PortraitOrientation
                return
            case "portrait-inverted":
                comp.screenOrientation = Qt.InvertedPortraitOrientation
                return
            case "landscape":
                comp.screenOrientation = Qt.LandscapeOrientation
                return
            case "landscape-inverted":
                comp.screenOrientation = Qt.InvertedLandscapeOrientation
                return
            default:
                comp.screenOrientation = orientationFromSensor()
                return
            }
        }

        function hideAllWindows() {
            setCurrentWindow(root.homeWindow)
            lastClick = null
        }
    }
}
