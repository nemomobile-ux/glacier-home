/*
 * Copyright (C) 2026 Chupligin Sergey <neochapay@gmail.com>
 *
 * You may use this file under the terms of BSD license as follows:
 */

import QtQuick
import Nemo
import Nemo.Controls
import Nemo.Configuration

import org.nemomobile.lipstick
import org.nemomobile.devicelock
import org.nemomobile.systemsettings 1.0

import "../feedspage"
import "../notifications"

Item {
    id: root
    anchors.fill: parent

    // 0 closed, 1 shade open (quick panel), 2 expanded (control center expanded)
    property int stage: 0
    property bool animating: heightAnim.running
    property real compactHeight: desktop.height
    property real expandedHeight: desktop.height
    property Item blurSourceItem: null
    property real dragThreshold: Theme.itemHeightLarge
    property bool locked: DeviceLock.state >= DeviceLock.Locked
    property var desktopModel: null

    // 0 = never, 1 = notifications only, 2 = full
    property int lockscreenPolicy: shadeOnLockscreen.value

    ConfigurationValue {
        id: shadeOnLockscreen
        key: "/home/glacier/homeScreen/shadeOnLockscreen"
        defaultValue: 1
    }

    DisplaySettings {
        id: displaySettings
    }

    readonly property bool lockscreenVisible: LipstickSettings.lockscreenVisible
    readonly property bool mayOpenOnLockscreen: !lockscreenVisible || lockscreenPolicy > 0
    readonly property bool togglesEnabled: !locked && (!lockscreenVisible || lockscreenPolicy === 2)

    signal closeRequested()

    visible: panel.height > 0 || scrim.opacity > 0
    z: 190

    function openCompact() {
        if (!mayOpenOnLockscreen) return
        stage = 1
    }

    function openExpanded() {
        if (!mayOpenOnLockscreen) return
        stage = 2
    }

    function close() {
        stage = 0
    }

    function toggle() {
        if (stage === 0) openCompact()
        else close()
    }

    function panelTargetHeight() {
        if (stage === 2) return expandedHeight
        if (stage === 1) return compactHeight
        return 0
    }

    Binding {
        target: Lipstick.compositor
        property: "shadePanelHeight"
        value: panel.height
        restoreMode: Binding.RestoreNone
    }

    property int dragMaxStage: 2
    property real dragStartHeight: 0

    function beginDrag(maxStage) {
        dragMaxStage = (maxStage === undefined) ? 2 : maxStage
        panelBehavior.enabled = false
        dragStartHeight = panel.height
        panel.height = panel.height // break binding
    }

    function dragTo(targetHeight) {
        if (!mayOpenOnLockscreen && stage === 0) return
        var limit = dragMaxStage >= 2 ? expandedHeight : compactHeight
        var clamped = Math.max(0, Math.min(limit, targetHeight))
        panel.height = clamped
    }

    function endDrag() {
        panelBehavior.enabled = true
        var targetStage = 0
        if (dragMaxStage >= 2 && panel.height > expandedHeight * 0.72) {
            targetStage = 2
        } else if (panel.height > compactHeight * 0.35) {
            targetStage = 1
        } else {
            targetStage = 0
        }
        stage = targetStage
        panel.height = Qt.binding(function() { return root.panelTargetHeight() })
    }

    onStageChanged: {
        if (stage === 0) {
            closeRequested()
        }
    }

    // Dimmed background behind the shade
    Rectangle {
        id: scrim
        anchors.fill: parent
        color: "#000000"
        opacity: panel.height > 0 ? Math.min(0.45, (panel.height / Math.max(1, root.expandedHeight)) * 0.45) : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: 120 } }

        MouseArea {
            anchors.fill: parent
            enabled: root.stage > 0
            onClicked: root.close()
        }
    }

    Rectangle {
        id: panel
        width: root.width
        height: root.panelTargetHeight()
        anchors.top: parent.top
        color: Qt.rgba(0.16, 0.16, 0.18, 0.55)
        border.width: 0
        clip: true

        Behavior on height {
            id: panelBehavior
            NumberAnimation {
                id: heightAnim
                duration: 220
                easing.type: Easing.OutCubic
            }
        }

        Item {
            id: blurLayer
            anchors.fill: parent
            visible: true

            ShaderEffectSource {
                id: wallpaperSource
                anchors.fill: parent
                sourceItem: root.blurSourceItem ? root.blurSourceItem : (typeof backgroundLayer !== "undefined" ? backgroundLayer : (typeof wallpaper !== "undefined" ? wallpaper : null))
                sourceRect: Qt.rect(0, 0, panel.width, panel.height)
                hideSource: false
                smooth: true
                visible: false
            }

            ShaderEffect {
                id: blurH
                anchors.fill: parent
                property var source: wallpaperSource
                property size pixelSize: Qt.size(4.0 / Math.max(1, width), 4.0 / Math.max(1, height))
                fragmentShader: "shadeblur_h.frag.qsb"
                visible: false
            }

            ShaderEffectSource {
                id: blurHSource
                anchors.fill: parent
                sourceItem: blurH
                hideSource: false
                smooth: true
                visible: false
                live: root.visible
            }

            ShaderEffect {
                id: blurV
                anchors.fill: parent
                visible: !(Lipstick.compositor && Lipstick.compositor.appActive)
                property var source: blurHSource
                property size pixelSize: Qt.size(4.0 / Math.max(1, width), 4.0 / Math.max(1, height))
                fragmentShader: "shadeblur_v.frag.qsb"
            }

            Rectangle {
                anchors.fill: parent
                color: Qt.rgba(0.02, 0.02, 0.04, 0.55)
            }
        }

        Item {
            id: panelInner
            anchors.fill: parent
            anchors.topMargin: statusbar.height + Theme.itemSpacingSmall
            anchors.leftMargin: Theme.itemSpacingLarge
            anchors.rightMargin: Theme.itemSpacingLarge
            anchors.bottomMargin: Theme.itemSpacingLarge

            Flickable {
                id: shadeFlickable
                anchors.fill: parent
                contentHeight: contentColumn.height
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                interactive: root.stage > 0

                Column {
                    id: contentColumn
                    width: shadeFlickable.width
                    spacing: Theme.itemSpacingMedium

                    Item {
                        id: dateRow
                        width: parent.width
                        height: Theme.itemHeightExtraLarge

                        Label {
                            id: displayDayOfWeek
                            text: Qt.locale().toString(wallClock.time, qsTr("dddd, MMMM d"))
                            color: Theme.textColor
                            font.pixelSize: Theme.fontSizeLarge
                            anchors {
                                left: parent.left
                                verticalCenter: parent.verticalCenter
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            property real startY: 0
                            onPressed: function(mouse) { startY = mouse.y }
                            onPositionChanged: function(mouse) {
                                if (startY - mouse.y > Theme.itemHeightLarge) {
                                    root.close()
                                }
                            }
                        }
                    }

                    Rectangle {
                        id: quickPanel
                        width: parent.width
                        height: quickPanelColumn.height + Theme.itemSpacingLarge * 2
                        radius: Theme.dp(24)
                        color: Qt.rgba(1, 1, 1, 0.10)
                        border.width: 0

                        Column {
                            id: quickPanelColumn
                            anchors {
                                left: parent.left
                                right: parent.right
                                top: parent.top
                                margins: Theme.itemSpacingLarge
                            }
                            spacing: Theme.itemSpacingLarge

                            ControlCenter {
                                id: controlCenter
                                width: parent.width
                                height: root.stage >= 2 ? Theme.itemHeightExtraLarge * 2 + Theme.itemSpacingLarge : Theme.itemHeightExtraLarge
                                enabled: root.togglesEnabled
                                opacity: enabled ? 1.0 : 0.45
                            }

                            Item {
                                id: brightnessRow
                                width: parent.width
                                height: Theme.itemHeightMedium
                                visible: displaySettings.maximumBrightness > 0

                                Slider {
                                    id: brightnessSlider
                                    anchors {
                                        left: parent.left
                                        right: parent.right
                                        verticalCenter: parent.verticalCenter
                                    }
                                    from: 0
                                    to: displaySettings.maximumBrightness
                                    stepSize: 1
                                    value: displaySettings.brightness
                                    enabled: !displaySettings.autoBrightnessEnabled && root.togglesEnabled
                                    opacity: enabled ? 1.0 : 0.5
                                    onPressedChanged: SwipeDetector.enabled = !pressed
                                    onValueChanged: {
                                        if (pressed) {
                                            displaySettings.brightness = value
                                        }
                                    }
                                }
                            }
                        }
                    }

                    MediaCard {
                        width: parent.width
                        desktopModel: root.desktopModel
                    }

                    Label {
                        text: qsTr("Other notifications")
                        color: Theme.textColor
                        font.pixelSize: Theme.fontSizeSmall
                        font.bold: true
                        opacity: 0.9
                        visible: notifRepeater.count > 0
                    }

                    Repeater {
                        id: notifRepeater
                        model: NotificationListModel {
                            id: notifmodel
                        }
                        delegate: Item {
                            width: contentColumn.width
                            height: notifItem.height + Theme.itemSpacingSmall
                            visible: true
                            clip: true

                            Rectangle {
                                anchors.fill: parent
                                radius: Theme.dp(20)
                                color: Qt.rgba(1, 1, 1, 0.08)
                                visible: notifItem.visible
                            }

                            NotificationItem {
                                id: notifItem
                                width: parent.width - Theme.itemSpacingMedium * 2
                                anchors.horizontalCenter: parent.horizontalCenter
                                anchors.verticalCenter: parent.verticalCenter
                                Connections {
                                    target: timestampTimer
                                    function onTriggered() {
                                        notifItem.refreshTimestamp()
                                    }
                                    function onRunningChanged(running) {
                                        if (timestampTimer.running) {
                                            notifItem.refreshTimestamp()
                                        }
                                    }
                                }
                            }
                        }
                    }

                    Item { width: 1; height: Theme.itemSpacingLarge }
                }
            }


        }

        Rectangle {
            id: handle
            width: Theme.itemHeightSmall
            height: Theme.itemSpacingSmall
            radius: height / 2
            color: Theme.textColor
            opacity: 0.35
            anchors {
                horizontalCenter: parent.horizontalCenter
                bottom: parent.bottom
                bottomMargin: Theme.itemSpacingSmall
            }
        }

        MouseArea {
            id: shadeDragArea
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: Math.round(root.height * 0.25)
            enabled: root.stage > 0
            property real pressY: 0
            property bool dragging: false

            onPressed: function(mouse) {
                pressY = mapToItem(root, mouse.x, mouse.y).y
                dragging = false
            }
            onPositionChanged: function(mouse) {
                var currentY = mapToItem(root, mouse.x, mouse.y).y
                var dy = currentY - pressY
                if (!dragging && Math.abs(dy) > Theme.itemSpacingSmall) {
                    dragging = true
                    root.beginDrag()
                }
                if (dragging) {
                    var base = root.stage === 2 ? root.expandedHeight : (root.stage === 1 ? root.compactHeight : 0)
                    root.dragTo(base + dy)
                }
            }
            onReleased: function() {
                if (dragging) {
                    root.endDrag()
                } else {
                    if (root.stage === 1) root.openExpanded()
                    else if (root.stage === 2) root.close()
                }
            }
            onCanceled: {
                if (dragging) {
                    root.endDrag()
                }
            }
        }
    }

    Timer {
        id: timestampTimer
        interval: 60000
        running: root.stage > 0
        repeat: true
    }

    Connections {
        target: Lipstick.compositor
        function onWindowAdded(window) {
            if (window && window.category === "" && window.title !== "Home") {
                root.close()
            }
        }
        function onWindowRaised(window) {
            if (window && window.category === "" && window.title !== "Home") {
                root.close()
            }
        }
        function onDisplayOff() {
            root.close()
        }
    }

    Connections {
        target: lockScreen
        function onVisibleChanged() {
            if (LipstickSettings.lockscreenVisible) {
                if (root.lockscreenPolicy === 0) {
                    root.close()
                }
            }
        }
    }
}
