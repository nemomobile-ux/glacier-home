/*
 * Copyright (C) 2026 Chupligin Sergey <neochapay@gmail.com>
 *
 * You may use this file under the terms of BSD license as follows:
 */

import QtQuick
import Nemo
import Nemo.Controls
import Nemo.Configuration
import Nemo.Notifications 1.0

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

    property var expandedGroups: ({})
    property var notificationGroups: []

    function groupKeyForNotification(n) {
        if (!n) {
            return "unknown"
        }
        var key = n.appName || n.desktopEntry || "unknown"
        return String(key)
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
                        visible: notifmodel.count > 0
                    }

                    NotificationListModel {
                        id: notifmodel
                    }

                    Connections {
                        target: notifmodel
                        function onRowsInserted() { root.rebuildNotificationGroups() }
                        function onRowsRemoved() { root.rebuildNotificationGroups() }
                        function onModelReset() { root.rebuildNotificationGroups() }
                        function onLayoutChanged() { root.rebuildNotificationGroups() }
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
                            property string groupAppName: modelData ? String(modelData.appName || "") : ""
                            property string groupIcon: modelData ? String(modelData.appIcon || "") : ""
                            property var groupTimestamp: modelData ? modelData.timestamp : null
                        }
                        onCountChanged: root.rebuildNotificationGroups()
                        onItemAdded: root.rebuildNotificationGroups()
                        onItemRemoved: root.rebuildNotificationGroups()
                    }

                    Repeater {
                        id: notifGroupRepeater
                        model: root.notificationGroups.length
                        delegate: Item {
                            id: groupDelegate
                            width: contentColumn.width
                            property var group: root.notificationGroups[index] ? root.notificationGroups[index] : null
                            property string groupKey: group ? String(group.key) : ""
                            property bool expanded: root.expandedGroups[groupKey] === true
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
                                opacity: stacked ? 0.25 : 0.0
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
                                opacity: stacked ? 0.35 : 0.0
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
                                                var next = Object.assign({}, root.expandedGroups)
                                                next[groupDelegate.groupKey] = !groupDelegate.expanded
                                                root.expandedGroups = next
                                            }
                                            onGroupRemoveRequested: {
                                                root.removeNotificationGroup(groupDelegate.group)
                                            }
                                            onInteracted: {
                                                if (groupDelegate.expanded && groupDelegate.itemCount > 2) {
                                                    collapseTimer.restart()
                                                }
                                            }
                                            Connections {
                                                target: timestampTimer
                                                function onTriggered() {
                                                    notifItemDelegate.refreshTimestamp()
                                                }
                                                function onRunningChanged(running) {
                                                    if (timestampTimer.running) {
                                                        notifItemDelegate.refreshTimestamp()
                                                    }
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
                                    var next = Object.assign({}, root.expandedGroups)
                                    next[groupDelegate.groupKey] = false
                                    root.expandedGroups = next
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
