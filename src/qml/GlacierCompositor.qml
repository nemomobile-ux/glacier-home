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
import org.nemomobile.glacier

import "compositor"

Item {
    id: root
    anchors.fill: parent
    property bool isShaderUsed: false
    property bool gestureSwipeActive: false
    property bool swipeAxisDecided: false
    property bool swipeHorizontal: false
    readonly property bool appTransitioning: gestureSwipeActive
        || swipeAnimation.running
        || swipeCloseAnimation.running
        || cancelAnimation.running
        || (comp ? comp.windowAnimationRunning : false)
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
        id: infinityPager
        key: "/home/glacier/homeScreen/infinityPager"
        defaultValue: false
    }

    ConfigurationValue {
        id: windowedMode
        key: "/home/glacier/windowedMode"
        defaultValue: false
    }

    StatusbarInApps {
        id: statusbarInApps
        appActive: comp ? comp.appActive : false
        shadeOpen: comp ? comp.shadePanelHeight > 0 : false
        barHeight: Math.round(Math.min(Screen.width, Screen.height) * 0.07)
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
            z: comp ? (comp.homeActive || comp.shadePanelHeight > 0 ? 4 : 1) : -1
            anchors.fill: parent
            visible: true
        }



        Item {
            id: appLayer
            z: 2

            property real statusBarHeight: statusbarInApps.appTop
            property int o: statusbarLayer.o
            property real barH: statusbarLayer.barH
            readonly property bool _landscape: (o === 0 || o === 180)
            readonly property real _offset: statusBarHeight > 0 ? barH : 0

            x: (o === 270) ? _offset : 0
            y: (o === 0) ? _offset : 0
            width: _landscape ? parent.width : (parent.width - _offset)
            height: _landscape ? (parent.height - _offset) : parent.height
            visible: comp ? comp.appActive && !LipstickSettings.lockscreenVisible : false

            onHeightChanged: {
                if (comp && comp.topmostApplicationWindow && comp.topmostApplicationWindow.window
                        && comp.topmostApplicationWindow.window.fullscreen !== true
                        && !root.gestureSwipeActive && !swipeCloseAnimation.running && !swipeAnimation.running && !cancelAnimation.running) {
                    var w = comp.topmostApplicationWindow.window
                    if (windowedMode.value === false || (w.width > width || w.height > height)) {
                        w.resize(Qt.size(width, height))
                    }
                }
            }
            onWidthChanged: {
                if (comp && comp.topmostApplicationWindow && comp.topmostApplicationWindow.window
                        && comp.topmostApplicationWindow.window.fullscreen !== true
                        && !root.gestureSwipeActive && !swipeCloseAnimation.running && !swipeAnimation.running && !cancelAnimation.running) {
                    var w = comp.topmostApplicationWindow.window
                    if (windowedMode.value === false || (w.width > width || w.height > height)) {
                        w.resize(Qt.size(width, height))
                    }
                }
            }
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
            id: shadeBlurOverlay
            anchors.left: parent.left
            anchors.right: parent.right
            y: appLayer.y
            height: comp ? Math.max(0, comp.shadePanelHeight - y) : 0
            visible: comp && comp.appActive && comp.shadePanelHeight > 0
            z: 3
            clip: true

            ShaderEffectSource {
                id: appShadeSource
                anchors.fill: parent
                sourceItem: appLayer
                sourceRect: Qt.rect(0, 0, width, height)
                hideSource: false
                smooth: true
                visible: false
            }

            ShaderEffect {
                id: appShadeBlurH
                anchors.fill: parent
                property var source: appShadeSource
                property size pixelSize: Qt.size(4.0 / Math.max(1, width), 4.0 / Math.max(1, height))
                fragmentShader: "mainscreen/shadeblur_h.frag.qsb"
                visible: false
            }

            ShaderEffectSource {
                id: appShadeBlurHSource
                anchors.fill: parent
                sourceItem: appShadeBlurH
                hideSource: false
                smooth: true
                visible: false
            }

            ShaderEffect {
                id: appShadeBlurV
                anchors.fill: parent
                property var source: appShadeBlurHSource
                property size pixelSize: Qt.size(4.0 / Math.max(1, width), 4.0 / Math.max(1, height))
                fragmentShader: "mainscreen/shadeblur_v.frag.qsb"
            }

            Rectangle {
                anchors.fill: parent
                color: Qt.rgba(0.02, 0.02, 0.04, 0.55)
            }
        }

        Item {
            id: statusbarLayer
            z: 6
            property int o: {
                if (!comp || comp.screenOrientation === undefined)
                    return 0
                var a = Screen.angleBetween(comp.screenOrientation, Screen.primaryOrientation)
                return ((a % 360) + 360) % 360
            }
            property real barH: Math.round(Math.min(Screen.width, Screen.height) * 0.07)
            width: (o === 90 || o === 270) ? parent.height : parent.width
            height: barH
            x: {
                if (o === 270) return -(parent.height - barH) / 2
                if (o === 90) return parent.width - (parent.height + barH) / 2
                return 0
            }
            y: {
                if (o === 90 || o === 270) return (parent.height - barH) / 2
                if (o === 180) return parent.height - barH
                return 0
            }
            rotation: o
            transformOrigin: Item.Center
            visible: {
                var topmost = comp ? comp.topmostWindow : null
                if (topmost && topmost.fullscreen === true) return false
                return statusbarInApps.shown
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
            id: notificationLayer
            z: 6
        }
        Item {
            id: alarmsLayer
            // Above the home screen and its lock screen
            z: 6
        }
    }

    Binding {
        target: SwipeDetector
        property: "orientation"
        value: comp ? Screen.angleBetween(comp.screenOrientation, Screen.primaryOrientation) : 0
    }

    // A swipe for the system starts this close to the screen edge; the rest of the edge area belongs to the app
    // (for example the header drawer of an app in landscape)
    Binding {
        target: SwipeDetector
        property: "edgeSize"
        value: Theme.dp(20)
    }

    Connections {
        target: SwipeDetector

        function swipeTargetLayer() {
            if (!comp) return appLayer
            return comp.topmostAlarmWindow == null ? appLayer : alarmsLayer
        }

        function swipeTargetBaseY() {
            return swipeTargetLayer() === appLayer ? appLayer.statusBarHeight : 0
        }

        function resetAppSwipe() {
            if (swipeCloseAnimation.running || swipeAnimation.running || cancelAnimation.running) {
                return
            }
            var w = comp ? comp.topmostWindow : null
            var layer = swipeTargetLayer()
            cancelOpacity.target = w
            cancelX.target = layer
            cancelY.target = layer
            cancelX.to = 0
            cancelY.to = swipeTargetBaseY()
            cancelAnimation.start()
        }

        function onDeltaChanged() {
            if (!SwipeDetector.active) {
                return
            }
            if (!comp || !comp.appActive || !comp.topmostWindow || comp.shadePanelHeight > 0 || LipstickSettings.lockscreenVisible) {
                return
            }
            if (!SwipeDetector.edgeGesture) {
                return
            }
            if (SwipeDetector.edge === SwipeDetector.Top) {
                return
            }
            if (swipeCloseAnimation.running || swipeAnimation.running) {
                return
            }
            if (cancelAnimation.running) {
                cancelAnimation.stop()
            }

            var layer = swipeTargetLayer()
            var baseY = swipeTargetBaseY()
            var ldx = SwipeDetector.deltaX
            var ldy = SwipeDetector.deltaY
            var o = comp ? Screen.angleBetween(comp.screenOrientation, Screen.primaryOrientation) : 0
            o = ((o % 360) + 360) % 360
            var dx = ldx
            var dy = ldy
            if (o === 90) { dx = -ldy; dy = ldx }
            else if (o === 180) { dx = -ldx; dy = -ldy }
            else if (o === 270) { dx = ldy; dy = -ldx }
            if (!root.gestureSwipeActive) {
                if (Math.abs(dx) < 10 && Math.abs(dy) < 10) {
                    return
                }
                root.gestureSwipeActive = true
                root.swipeAxisDecided = false
                if (comp.homeWindow) {
                    comp.homeWindow.visible = true
                    comp.homeWindow.opacity = 1.0
                    if (comp.homeWindow.window) {
                        comp.homeWindow.window.visible = true
                    }
                }
            }

            if (!root.swipeAxisDecided) {
                if (Math.abs(dx) >= 12 || Math.abs(dy) >= 12) {
                    root.swipeHorizontal = Math.abs(dx) > Math.abs(dy)
                    root.swipeAxisDecided = true
                } else {
                    return
                }
            }

            if (root.swipeHorizontal) {
                layer.x = dx
                layer.y = baseY
                comp.topmostWindow.opacity = 1.0 - Math.min(1.0, Math.abs(dx) / Math.max(1, root.width))
            } else {
                layer.y = baseY + dy
                layer.x = 0
                comp.topmostWindow.opacity = 1.0 - Math.min(1.0, Math.abs(dy) / Math.max(1, root.height))
            }
        }

        function onActiveChanged() {
            if (!SwipeDetector.active) {
                if (root.gestureSwipeActive) {
                    resetAppSwipe()
                } else {
                    root.swipeAxisDecided = false
                    appLayer.x = Qt.binding(function() { return (appLayer.o === 270) ? appLayer._offset : 0 })
                    appLayer.y = Qt.binding(function() { return (appLayer.o === 0) ? appLayer._offset : 0 })
                    alarmsLayer.x = 0
                    alarmsLayer.y = 0
                    if (comp && comp.topmostWindow) {
                        comp.topmostWindow.opacity = 1.0
                    }
                }
            }
        }

        function onSwipeDetected(direction) {
            if (LipstickSettings.lockscreenVisible && comp && comp.homeActive) {
                if (direction === SwipeDetector.Down) {
                    LipstickSettings.lockScreen(true)
                    comp.setDisplayOff()
                }
                return
            }

            if (!comp || !comp.appActive || !comp.topmostWindow || comp.shadePanelHeight > 0) {
                root.gestureSwipeActive = false
                return
            }
            if (!SwipeDetector.edgeGesture) {
                root.gestureSwipeActive = false
                return
            }

            var layer = swipeTargetLayer()
            var baseY = swipeTargetBaseY()
            var o2 = comp ? Screen.angleBetween(comp.screenOrientation, Screen.primaryOrientation) : 0
            o2 = ((o2 % 360) + 360) % 360
            var ldxDir = 0
            var ldyDir = 0
            if (direction === SwipeDetector.Up) ldyDir = -1
            else if (direction === SwipeDetector.Down) ldyDir = 1
            else if (direction === SwipeDetector.LeftDir) ldxDir = -1
            else if (direction === SwipeDetector.RightDir) ldxDir = 1
            var dxDir = ldxDir
            var dyDir = ldyDir
            if (o2 === 90) { dxDir = -ldyDir; dyDir = ldxDir }
            else if (o2 === 180) { dxDir = -ldxDir; dyDir = -ldyDir }
            else if (o2 === 270) { dxDir = ldyDir; dyDir = -ldxDir }

            if (direction === SwipeDetector.Up) {
                resetAppSwipe()
            } else if (direction === SwipeDetector.LeftDir || direction === SwipeDetector.RightDir) {
                swipeHomeOpacity.target = comp.topmostWindow
                swipeHomeX.target = layer
                swipeHomeY.target = layer
                swipeHomeX.to = dxDir !== 0 ? (dxDir < 0 ? -root.width : root.width) : layer.x
                swipeHomeY.to = dyDir !== 0 ? (dyDir < 0 ? -root.height : root.height) : baseY
                swipeAnimation.start()
            } else {
                resetAppSwipe()
            }
        }

        function onEdgeSwipeDetected(edge) {
            if (!comp || !comp.appActive || !comp.topmostWindow || comp.shadePanelHeight > 0) {
                root.gestureSwipeActive = false
                return
            }

            var layer = swipeTargetLayer()
            var baseY = swipeTargetBaseY()
            var oEdge = comp ? Screen.angleBetween(comp.screenOrientation, Screen.primaryOrientation) : 0
            oEdge = ((oEdge % 360) + 360) % 360
            var ldxDir = 0
            var ldyDir = 0
            if (edge === SwipeDetector.Bottom) ldyDir = -1
            else if (edge === SwipeDetector.Left) ldxDir = 1
            else if (edge === SwipeDetector.Right) ldxDir = -1
            var dxDir = ldxDir
            var dyDir = ldyDir
            if (oEdge === 90) { dxDir = -ldyDir; dyDir = ldxDir }
            else if (oEdge === 180) { dxDir = -ldxDir; dyDir = -ldyDir }
            else if (oEdge === 270) { dxDir = ldyDir; dyDir = -ldxDir }

            if (edge === SwipeDetector.Bottom && infinityPager.value) {
                // As in 1.x: a swipe up from the bottom edge closes the app
                swipeCloseAnimation.windowId = comp.topmostWindow.window.windowId
                swipeCloseOpacity.target = comp.topmostWindow
                swipeCloseX.target = layer
                swipeCloseY.target = layer
                swipeCloseX.to = dxDir !== 0 ? (dxDir < 0 ? -root.width : root.width) : layer.x
                swipeCloseY.to = dyDir !== 0 ? (dyDir < 0 ? -root.height : root.height) : baseY
                swipeCloseAnimation.start()
            } else if (edge === SwipeDetector.Bottom || edge === SwipeDetector.Left || edge === SwipeDetector.Right) {
                swipeHomeOpacity.target = comp.topmostWindow
                swipeHomeX.target = layer
                swipeHomeY.target = layer
                swipeHomeX.to = dxDir !== 0 ? (dxDir < 0 ? -root.width : root.width) : layer.x
                swipeHomeY.to = dyDir !== 0 ? (dyDir < 0 ? -root.height : root.height) : baseY
                swipeAnimation.start()
            } else {
                resetAppSwipe()
            }
        }
    }

    ParallelAnimation {
        id: swipeCloseAnimation
        property int windowId: 0

        NumberAnimation {
            id: swipeCloseOpacity
            property: "opacity"
            to: 0
            duration: 220
            easing.type: Easing.OutQuint
        }
        NumberAnimation {
            id: swipeCloseX
            property: "x"
            to: 0
            duration: 220
            easing.type: Easing.OutQuint
        }
        NumberAnimation {
            id: swipeCloseY
            property: "y"
            to: -root.height
            duration: 220
            easing.type: Easing.OutQuint
        }

        onFinished: {
            if (comp.topmostWindow) {
                comp.topmostWindow.opacity = 1.0
            }
            appLayer.x = Qt.binding(function() { return (appLayer.o === 270) ? appLayer._offset : 0 })
            appLayer.y = Qt.binding(function() { return (appLayer.o === 0) ? appLayer._offset : 0 })
            alarmsLayer.x = 0
            alarmsLayer.y = 0
            root.gestureSwipeActive = false
            root.swipeAxisDecided = false
            comp.setCurrentWindow(comp.homeWindow)
            if (swipeCloseAnimation.windowId > 0) {
                Lipstick.compositor.closeClientForWindowId(swipeCloseAnimation.windowId)
            }
        }
    }

    ParallelAnimation {
        id: swipeAnimation

        NumberAnimation {
            id: swipeHomeOpacity
            property: "opacity"
            to: 0
            duration: 220
            easing.type: Easing.OutQuint
        }
        NumberAnimation {
            id: swipeHomeX
            property: "x"
            to: 0
            duration: 220
            easing.type: Easing.OutQuint
        }
        NumberAnimation {
            id: swipeHomeY
            property: "y"
            to: 0
            duration: 220
            easing.type: Easing.OutQuint
        }

        onFinished: {
            if (comp.topmostWindow) {
                comp.topmostWindow.opacity = 1.0
            }
            appLayer.x = Qt.binding(function() { return (appLayer.o === 270) ? appLayer._offset : 0 })
            appLayer.y = Qt.binding(function() { return (appLayer.o === 0) ? appLayer._offset : 0 })
            alarmsLayer.x = 0
            alarmsLayer.y = 0
            root.gestureSwipeActive = false
            root.swipeAxisDecided = false
            comp.setCurrentWindow(comp.homeWindow)
        }
    }

    ParallelAnimation {
        id: cancelAnimation

        NumberAnimation {
            id: cancelOpacity
            property: "opacity"
            to: 1.0
            duration: 200
            easing.type: Easing.OutQuint
        }
        NumberAnimation {
            id: cancelX
            property: "x"
            to: 0
            duration: 200
            easing.type: Easing.OutQuint
        }
        NumberAnimation {
            id: cancelY
            property: "y"
            to: 0
            duration: 200
            easing.type: Easing.OutQuint
        }

        onFinished: {
            if (comp && comp.topmostWindow) {
                comp.topmostWindow.opacity = 1.0
            }
            appLayer.x = Qt.binding(function() { return (appLayer.o === 270) ? appLayer._offset : 0 })
            appLayer.y = Qt.binding(function() { return (appLayer.o === 0) ? appLayer._offset : 0 })
            alarmsLayer.x = 0
            alarmsLayer.y = 0
            root.gestureSwipeActive = false
            root.swipeAxisDecided = false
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
            WindowFitAppArea {
                window: appWrapper.window
                enabled: appWrapper.parent === appLayer
                screenSize: Qt.size(root.width, root.height)
                areaSize: Qt.size(appLayer.width, appLayer.height)
            }
        }
    }

    Component {
        id: alphaWrapper
        WindowWrapperAlpha {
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


        property real shadePanelHeight: 0
        property bool gestureSwipeActive: root.gestureSwipeActive
        property bool windowAnimationRunning: false
        readonly property bool appTransitioning: root.appTransitioning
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
                // If not windowed mode make app fullscreen. In windowed mode too, a window as big as the screen
                // (lipstick starts each one maximized) gets the space below the status bar, or its bottom is cut off.
                if (windowedMode.value === false || (window.width >= root.width && window.height >= root.height)) {
                    window.resize(Qt.size(appLayer.width, appLayer.height))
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
                    w.previousWindow = topmostWindow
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
                comp.windowAfterUnlock = w.previousWindow
            }
            if (w && comp.topmostAlarmWindow == w) {
                comp.topmostAlarmWindow = null
                setCurrentWindow(comp.homeWindow)
            }
            // As in GNOME Shell: the window below comes back, e.g. the app that opened a portal file chooser
            if (w) {
                for (let i = 0; i < appLayer.children.length; i++) {
                    if (appLayer.children[i].previousWindow === w)
                        appLayer.children[i].previousWindow = w.previousWindow
                }
                if (comp.topmostWindow == w)
                    setCurrentWindow(w.previousWindow)
            }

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
