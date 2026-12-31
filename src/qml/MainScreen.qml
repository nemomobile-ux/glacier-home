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
import Amber.Mpris 1.0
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
        // An open drawer would leave its blur over the pages. The launcher moves into the pages in pager.onLoaded.
        onValueChanged: {
            appDrawer.close()
            appSwitcher.close()
            notificationShade.close()
            if (!infinityPager.value) {
                launcher.parent = drawerContainer
            }
        }
    }

    HomescreenAppModel {
        id: homescreenModel
    }

    property var dockApps: homescreenModel.dockApps()

    Connections {
        target: homescreenModel
        function onDockAppsChanged() {
            desktop.dockApps = homescreenModel.dockApps()
        }
    }

    function dockBaseName(desktopFile) {
        var name = String(desktopFile)
        var parts = name.split("/")
        return parts[parts.length - 1]
    }

    function saveDockApps(apps) {
        var current = homescreenModel.dockApps()
        for (var i = current.length - 1; i >= 0; --i) {
            homescreenModel.removeDockApp(current[i])
        }
        for (var j = 0; j < apps.length; ++j) {
            homescreenModel.addDockApp(apps[j])
        }
        desktop.dockApps = homescreenModel.dockApps()
    }

    function addDockApp(desktopFile) {
        homescreenModel.addDockApp(desktopFile)
        desktop.dockApps = homescreenModel.dockApps()
    }

    function removeDockApp(desktopFile) {
        homescreenModel.removeDockApp(desktopFile)
        desktop.dockApps = homescreenModel.dockApps()
    }

    function moveDockApp(fromIndex, toIndex) {
        homescreenModel.moveDockApp(fromIndex, toIndex)
        desktop.dockApps = homescreenModel.dockApps()
    }

    function firstFreeDesktopCell() {
        var cols = 4
        var rows = 6
        var occupied = {}
        var apps = homescreenModel.desktopApps()
        for (var i = 0; i < apps.length; ++i) {
            if (apps[i].page === 0 && apps[i].itemType !== "widget") {
                occupied[apps[i].gridX + "," + apps[i].gridY] = true
            }
        }
        for (var y = 0; y < rows; ++y) {
            for (var x = 0; x < cols; ++x) {
                if (!occupied[x + "," + y]) {
                    return { "gridX": x, "gridY": y, "page": 0 }
                }
            }
        }
        return { "gridX": 0, "gridY": 0, "page": 0 }
    }

    function moveDockAppToDesktop(desktopFile, dropX, dropY) {
        var name = dockBaseName(desktopFile)
        removeDockApp(name)

        var cols = 4
        var rows = 6
        var gridX = Math.floor((dropX / appDock.width) * cols)
        if (gridX < 0) {
            gridX = 0
        }
        if (gridX > cols - 1) {
            gridX = cols - 1
        }

        var desktopTop = statusbar.height + Theme.itemSpacingLarge
        var dockWidth = Math.min(desktop.width, desktop.height)
        var desktopBottom = desktop.height - ((dockWidth / 4) * 0.58 + Theme.itemSpacingLarge * 3)
        var desktopH = desktopBottom - desktopTop
        var screenY = appDock.y + dropY
        var gridY = Math.floor(((screenY - desktopTop) / desktopH) * rows)
        if (gridY < 0) {
            gridY = 0
        }
        if (gridY > rows - 1) {
            gridY = rows - 1
        }

        var occupied = {}
        var apps = homescreenModel.desktopApps()
        for (var i = 0; i < apps.length; ++i) {
            if (apps[i].page === 0 && apps[i].itemType !== "widget") {
                occupied[apps[i].gridX + "," + apps[i].gridY] = true
            }
        }

        if (occupied[gridX + "," + gridY]) {
            var found = false
            for (var radius = 1; radius < Math.max(cols, rows) && !found; ++radius) {
                var candidates = [
                    { x: gridX, y: gridY - radius },
                    { x: gridX, y: gridY + radius },
                    { x: gridX - radius, y: gridY },
                    { x: gridX + radius, y: gridY }
                ]
                for (var c = 0; c < candidates.length; ++c) {
                    var cx = candidates[c].x
                    var cy = candidates[c].y
                    if (cx >= 0 && cx < cols && cy >= 0 && cy < rows && !occupied[cx + "," + cy]) {
                        gridX = cx
                        gridY = cy
                        found = true
                        break
                    }
                }
            }
        }

        homescreenModel.addDesktopApp(name, gridX, gridY, 0)
    }

    function moveDesktopAppToDock(desktopFile) {
        var name = dockBaseName(desktopFile)
        homescreenModel.removeDesktopApp(name)
        homescreenModel.addDockApp(name)
        desktop.dockApps = homescreenModel.dockApps()
    }

    function addAppToHomeScreen(desktopFile) {
        var name = dockBaseName(desktopFile)
        var cell = firstFreeDesktopCell()
        homescreenModel.addDesktopApp(name, cell.gridX, cell.gridY, cell.page)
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
            text: qsTr("The device is locked: the lock daemon did not start.")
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

        onPair: function(address) { bluetoothAgent.pair(address) }
        onUnPair: function(address) { bluetoothAgent.unPair(address) }
        onConnectDevice: function(address) { bluetoothAgent.connectDevice(address) }
    }

    DBusInterface {
        id: deviceLockControl
        bus: DBus.SystemBus
        service: "org.nemomobile.devicelock"
        path: "/devicelock"
        iface: "org.nemomobile.lipstick.devicelock"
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




    UsbModeDialog{
        id: usbModedDialog
    }

    property alias lockscreen: lockScreen
    property alias switcher: appSwitcher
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

    MprisController {
        id: mprisKeysController
    }

    Keys.onPressed: function(event) {
        if (event.key === Qt.Key_MediaNext) {
            if (mprisKeysController.canGoNext) {
                mprisKeysController.next()
                event.accepted = true
            }
        } else if (event.key === Qt.Key_MediaPrevious) {
            if (mprisKeysController.canGoPrevious) {
                mprisKeysController.previous()
                event.accepted = true
            }
        } else if (event.key === Qt.Key_MediaPlay
                   || event.key === Qt.Key_MediaPause
                   || event.key === Qt.Key_MediaTogglePlayPause) {
            if (mprisKeysController.canPlay || mprisKeysController.canPause) {
                mprisKeysController.playPause()
                event.accepted = true
            }
        } else if (event.key === Qt.Key_MediaStop) {
            if (mprisKeysController.canControl) {
                mprisKeysController.stop()
                event.accepted = true
            }
        }
    }

    //Todo: Property to set statusbar on top or bottom
    //Also todo: Make this a window?
    Statusbar {
        id: statusbar
        enabled: DeviceLock.state !== DeviceLock.Locked
        opacityStart: 1.0
        opacity: 0.0
        visible: false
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
        if (DeviceLock.enabled && DeviceLock.state === DeviceLock.Unlocked) {
            deviceLockControl.call("setState", DeviceLock.Locked)
        }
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
            if (LipstickSettings.lockscreenVisible) {
                notificationShade.close()
                homeDesktop.closeFolder()
            }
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

        HomeDesktop {
            id: homeDesktop
            width: pager.width
            height: pager.height
            launcherModel: launcher.launcherFolderModel
            homescreenModel: homescreenModel
            switcher: appSwitcher
            dockTopY: appDock.y
            dockFull: desktop.dockApps.length >= 4
            onOpenAppDrawer: appDrawer.open()
            onIconDragStarted: SwipeDetector.enabled = false
            onIconDragEnded: SwipeDetector.enabled = true
            onMoveIconToDock: function(desktopFile) { desktop.moveDesktopAppToDock(desktopFile) }
        }
    }

    // Settings > Desktop > infinite scrolling: the pages of glacier-home 1.x. The launcher and the switcher move
    // into them, and the drawer, the dock, the shade and their gestures are off.
    Component {
        id: infinityPagerView
        Pager {
            id: pager
            property alias launcherPage: launcherPage
            property alias switcherPage: switcherPage
            enabled: Lipstick.compositor.state != "controlCenter" && notificationShade.stage === 0
            turned: desktop.parent ? desktop.parent.rotation % 180 !== 0 : false
            // New pages for each pager: a PathView leaves the pages of an earlier PathView hidden until they move
            model: ObjectModel {
                FeedsPage {
                    width: pager.width
                    height: pager.height
                }
                Item {
                    id: launcherPage
                    width: pager.width
                    height: pager.height
                }
                Item {
                    id: switcherPage
                    width: pager.width
                    height: pager.height
                }
            }
            // Initial view should be the AppLauncher
            currentIndex: 1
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


    Item {
        id: backgroundLayer
        anchors.fill: parent
        visible: !Lipstick.compositor || !Lipstick.compositor.appActive || (Lipstick.compositor.appTransitioning === true)

        Wallpaper{
            id: wallpaper
            anchors.fill: parent
            z: -100
        }

        Loader {
            id: pager
            anchors.fill: parent
            sourceComponent: infinityPager.value ? infinityPagerView : listPagerView
            onLoaded: {
                if (item.launcherPage) {
                    launcher.parent = item.launcherPage
                }
            }
        }

        AppDock {
            id: appDock
            width: Math.min(parent.width, parent.height) - Theme.itemSpacingLarge * 2
            anchors {
                horizontalCenter: parent.horizontalCenter
                bottom: parent.bottom
                bottomMargin: Theme.itemSpacingLarge
            }
            launcherModel: launcher.launcherFolderModel
            dockApps: desktop.dockApps
            switcher: appSwitcher
            z: 20
            visible: !infinityPager.value && !appDrawer.opened && !appSwitcher.opened && (!Lipstick.compositor || !Lipstick.compositor.appActive || (Lipstick.compositor.appTransitioning === true))
            onRemoveRequested: function(desktopFile) { desktop.removeDockApp(desktopFile) }
            onMoveRequested: function(fromIndex, toIndex) { desktop.moveDockApp(fromIndex, toIndex) }
            onOrderChanged: function(apps) { desktop.saveDockApps(apps) }
            onAppDraggedOut: function(desktopFile, x, y) { desktop.moveDockAppToDesktop(desktopFile, x, y) }
            onDragStarted: SwipeDetector.enabled = false
            onDragEnded: SwipeDetector.enabled = true
        }
    }

    Item {
        id: appDrawer
        anchors.fill: parent
        z: 150
        visible: drawerContainer.y > -parent.height && drawerContainer.y < parent.height
        property bool opened: false
        property bool openFromTop: false

        function open(fromTop) {
            openFromTop = (fromTop === true)
            opened = true
        }
        function close(fromTop) {
            if (fromTop !== undefined) {
                openFromTop = (fromTop === true)
            }
            opened = false
        }

        Rectangle {
            anchors.fill: parent
            color: "#000000"
            opacity: 1.0 - (Math.abs(drawerContainer.y) / Math.max(1, appDrawer.height)) * 0.6
            visible: Math.abs(drawerContainer.y) < appDrawer.height
        }

        Item {
            id: drawerContainer
            width: parent.width
            height: parent.height
            y: appDrawer.opened ? 0 : (appDrawer.openFromTop ? -parent.height : parent.height)

            Item {
                id: drawerBlurLayer
                anchors.fill: parent

                ShaderEffectSource {
                    id: drawerWallpaperSource
                    anchors.fill: parent
                    sourceItem: typeof backgroundLayer !== "undefined" ? backgroundLayer : (typeof wallpaper !== "undefined" ? wallpaper : null)
                    sourceRect: Qt.rect(0, 0, drawerContainer.width, drawerContainer.height)
                    hideSource: false
                    smooth: true
                    visible: false
                }

                ShaderEffect {
                    id: drawerBlurH
                    anchors.fill: parent
                    property var source: drawerWallpaperSource
                    property size pixelSize: Qt.size(4.0 / Math.max(1, width), 4.0 / Math.max(1, height))
                    fragmentShader: "mainscreen/shadeblur_h.frag.qsb"
                    visible: false
                }

                ShaderEffectSource {
                    id: drawerBlurHSource
                    anchors.fill: parent
                    sourceItem: drawerBlurH
                    hideSource: false
                    smooth: true
                    visible: false
                    live: appDrawer.visible
                }

                ShaderEffect {
                    id: drawerBlurV
                    anchors.fill: parent
                    property var source: drawerBlurHSource
                    property size pixelSize: Qt.size(4.0 / Math.max(1, width), 4.0 / Math.max(1, height))
                    fragmentShader: "mainscreen/shadeblur_v.frag.qsb"
                }

                Rectangle {
                    anchors.fill: parent
                    color: Qt.rgba(0.02, 0.02, 0.04, 0.55)
                }
            }

            AppLauncher {
                id: launcher
                // Moved by pager.onLoaded and infinityPager.onValueChanged
                anchors.fill: parent
                switcher: appSwitcher
                dockApps: desktop.dockApps
                onCloseDrawer: appDrawer.close()
                onAddToDock: function(desktopFile) { desktop.addDockApp(desktopFile) }
                onRemoveFromDock: function(desktopFile) { desktop.removeDockApp(desktopFile) }
                onAddToHomeScreen: function(desktopFile) { desktop.addAppToHomeScreen(desktopFile) }
            }
        }

        MouseArea {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            height: statusbar.height
            enabled: appDrawer.opened
            onClicked: appDrawer.close()
        }
    }

    property bool suppressDrawerSwipe: false

    Timer {
        id: suppressDrawerSwipeTimer
        interval: 400
        repeat: false
        onTriggered: desktop.suppressDrawerSwipe = false
    }

    Connections {
        target: notificationShade
        function onStageChanged() {
            if (notificationShade.stage === 0) {
                desktop.suppressDrawerSwipe = true
                suppressDrawerSwipeTimer.restart()
            }
            if (Lipstick.compositor) {
                Lipstick.compositor.shadePanelHeight = notificationShade.stage > 0 ? notificationShade.height : 0
            }
        }
    }

    Connections {
        target: SwipeDetector

        function onActiveChanged() {
            if (SwipeDetector.active) {
                launcher.swipeStarted()
            }
        }

        function onSwipeDetected(direction) {
            if (infinityPager.value) {
                return
            }
            if (notificationShade.stage > 0) {
                desktop.suppressDrawerSwipe = true
                suppressDrawerSwipeTimer.restart()
                return
            }

            if (desktop.suppressDrawerSwipe
                    || LipstickSettings.lockscreenVisible
                    || (Lipstick.compositor && Lipstick.compositor.appActive)) {
                return
            }

            if (appSwitcher.opened) {
                if (direction === SwipeDetector.Down) {
                    appSwitcher.close()
                }
                return
            }

            if (appDrawer.opened) {
                if ((direction === SwipeDetector.Up || direction === SwipeDetector.Down)
                        && launcher.swipeClosesDrawer(direction === SwipeDetector.Down)) {
                    appDrawer.close(direction === SwipeDetector.Down)
                }
                return
            }

            if (direction === SwipeDetector.Up || direction === SwipeDetector.Down) {
                var currentItem = pager.item ? pager.item.currentItem : null
                if (currentItem === homeDesktop && desktop.displayOn && !homeDesktop.folderOpen) {
                    appDrawer.open(direction === SwipeDetector.Up)
                }
            }
        }

        function onEdgeSwipeDetected(edge) {
            if (infinityPager.value) {
                return
            }
            if (edge === SwipeDetector.Top) {
                if (appDrawer.opened) {
                    appDrawer.close(true)
                    return
                }
                if (!LipstickSettings.lockscreenVisible || notificationShade.lockscreenPolicy > 0) {
                    notificationShade.openExpanded()
                }
                return
            }

            if (edge === SwipeDetector.Bottom) {
                if (notificationShade.stage > 0) {
                    notificationShade.close()
                    desktop.suppressDrawerSwipe = true
                    suppressDrawerSwipeTimer.restart()
                    return
                }
                if (desktop.suppressDrawerSwipe || LipstickSettings.lockscreenVisible) {
                    return
                }
                if (appDrawer.opened) {
                    appDrawer.close(false)
                }
                if (appSwitcher.opened) {
                    appSwitcher.close()
                } else {
                    appSwitcher.open()
                }
            }
        }
    }

    AppSwitcher {
        id: appSwitcher
        parent: pager.item && pager.item.switcherPage ? pager.item.switcherPage : desktop
        page: infinityPager.value
        anchors.fill: parent
        z: 155
        launcherModel: launcher.launcherFolderModel
    }

    Connections {
        target: appDrawer
        function onOpenedChanged() {
            if (appDrawer.opened) {
                homeDesktop.closeFolder()
            }
        }
    }

    Connections {
        target: notificationShade
        function onStageChanged() {
            if (notificationShade.stage > 0) {
                homeDesktop.closeFolder()
            }
        }
    }

    NotificationShade {
        id: notificationShade
        anchors.fill: parent
        z: LipstickSettings.lockscreenVisible ? 204 : 190
        blurSourceItem: LipstickSettings.lockscreenVisible ? lockScreen : backgroundLayer
        desktopModel: homescreenModel
    }

    MouseArea {
        id: shadePullArea
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: statusbar.height + Theme.itemSpacingSmall
        z: LipstickSettings.lockscreenVisible ? 205 : 202
        enabled: !infinityPager.value && (!LipstickSettings.lockscreenVisible || notificationShade.lockscreenPolicy > 0)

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
                desktop.suppressDrawerSwipe = true
                suppressDrawerSwipeTimer.restart()
                notificationShade.endDrag()
            } else {
                notificationShade.toggle()
            }
        }

        onCanceled: {
            if (dragging) {
                desktop.suppressDrawerSwipe = true
                suppressDrawerSwipeTimer.restart()
                notificationShade.endDrag()
            }
        }
    }

    Lockscreen {
        id: lockScreen
        width: parent.width
        height: parent.height
        z: 200
        x: 0
        y: LipstickSettings.lockscreenVisible ? 0 : -height
        visible: LipstickSettings.lockscreenVisible || lockscreenHideAnim.running

        Behavior on y {
            NumberAnimation {
                id: lockscreenHideAnim
                duration: 280
                easing.type: Easing.InOutCubic
            }
        }

        onVisibleChanged: {
            if (!visible) {
                desktop.suppressDrawerSwipe = true
                suppressDrawerSwipeTimer.restart()
            }
        }
    }

    AudioWarningDialog{
        id: audioWarningDialog
    }

    RebootDialog{
        id: rebootDialog
        focus: true
        z: 400
    }

    SailjailPermissionDialog{
        id: sailjailPermissionDialog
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

    Screenshot {
        id: threeFingerScreenshot
    }

    Connections {
        target: SwipeDetector
        function onThreeFingerSwipeDetected() {
            threeFingerScreenshot.capture()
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
