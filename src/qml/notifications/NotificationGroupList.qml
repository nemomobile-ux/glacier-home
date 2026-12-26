/****************************************************************************************
**
** Copyright (C) 2021-2026 Chupligin Sergey <neochapay@gmail.com>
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

import org.nemomobile.lipstick

Column {
    id: root

    property var expandedGroups: ({})
    property var notificationGroups: []
    readonly property int count: notifmodel ? (notifmodel.count || 0) : 0

    spacing: Theme.itemSpacingSmall

    function groupKeyForNotification(n) {
        if (!n) {
            return "unknown"
        }
        return String(n.appName || n.desktopEntry || "unknown")
    }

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

    Component.onCompleted: rebuildNotificationGroups()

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
            width: root.width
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

            function isInGroup(idx) {
                return indices.indexOf(idx) !== -1
            }
            function isFirstInGroup(idx) {
                return indices.length > 0 && indices[0] === idx
            }

            onExpandedChanged: {
                if (expanded && itemCount > 2) {
                    collapseTimer.restart()
                }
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
                radius: Theme.dp(28)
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
                radius: Theme.dp(28)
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
}
