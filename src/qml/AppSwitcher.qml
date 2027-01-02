import QtQuick
import org.nemomobile.lipstick
import Nemo
import Nemo.Controls
import org.nemomobile.glacier

import "appswitcher"

Item {
    id: switcherRoot

    property bool opened: false
    property alias runningAppsCount: switcherModel.itemCount
    property alias switchModel: switcherModel
    property var launcherModel: null
    // A page of the infinite pager is always open
    property bool page: false

    visible: page || opened || closeAnim.running
    opacity: page || opened ? 1 : 0

    function open() {
        opened = true
    }

    function close() {
        opened = false
    }

    Behavior on opacity {
        NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
    }

    NumberAnimation {
        id: closeAnim
        target: switcherRoot
        property: "opacity"
        duration: 0
    }

    onRunningAppsCountChanged: {
        if (runningAppsCount === 0) {
            close()
        }
    }

    GlacierWindowModel {
        id: switcherModel
    }

    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.55)

        MouseArea {
            anchors.fill: parent
            enabled: switcherRoot.opened
            onClicked: switcherRoot.close()
        }
    }

    Item {
        id: contentRoot
        anchors.fill: parent
        anchors.topMargin: statusbar.height + Theme.itemSpacingLarge
        anchors.bottomMargin: Theme.itemSpacingHuge

        MouseArea {
            anchors.fill: parent
            onClicked: switcherRoot.close()
        }

        Label {
            id: titleLabel
            anchors.top: parent.top
            anchors.horizontalCenter: parent.horizontalCenter
            text: qsTr("Recent apps")
            font.pixelSize: Theme.fontSizeLarge
            font.weight: Font.DemiBold
            color: Theme.textColor
        }



        Label {
            anchors.centerIn: parent
            visible: switcherModel.itemCount === 0
            text: qsTr("No recent apps")
            font.pixelSize: Theme.fontSizeMedium
            color: Theme.textColor
            opacity: 0.7
        }

        ListView {
            id: cardsList
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: titleLabel.bottom
            anchors.topMargin: Theme.itemSpacingLarge
            anchors.bottom: closeAllButton.top
            anchors.bottomMargin: Theme.itemSpacingLarge
            orientation: ListView.Horizontal
            // An empty list would take the taps on the background
            visible: count > 0
            clip: true
            spacing: Theme.itemSpacingLarge
            snapMode: ListView.SnapToItem
            highlightRangeMode: ListView.StrictlyEnforceRange
            preferredHighlightBegin: (width - currentItemWidth) / 2
            preferredHighlightEnd: (width + currentItemWidth) / 2
            cacheBuffer: width
            boundsBehavior: Flickable.StopAtBounds

            property real currentItemWidth: Math.min(width * 0.74, Theme.dp(420))
            property real cardHeight: height - Theme.itemSpacingSmall

            model: switcherModel

            delegate: Item {
                id: delegateRoot
                width: cardsList.currentItemWidth
                height: cardsList.cardHeight
                property string appIcon: switcherItem.appIcon

                function closeWindow() {
                    switcherItem.close()
                }

                // A tap beside the card, like a tap on the background
                MouseArea {
                    anchors.fill: parent
                    onClicked: switcherRoot.close()
                }

                SwitcherItem {
                    id: switcherItem
                    anchors.fill: parent
                    launcherModel: switcherRoot.launcherModel
                    // A card that moves up keeps the finger, also when it drifts sideways
                    onDraggingAwayChanged: cardsList.interactive = !draggingAway
                    onActivated: switcherRoot.close()
                    onDismissed: {
                        if (switcherModel.itemCount <= 1) {
                            switcherRoot.close()
                        }
                    }
                }
            }

            onCountChanged: {
                if (count === 0) {
                    switcherRoot.close()
                }
            }
        }

        Button {
            id: closeAllButton
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            visible: switcherModel.itemCount > 0
            text: qsTr("Close all")
            onClicked: {
                // The list has delegates only for the cards near the visible ones
                for (var i = cardsList.count - 1; i >= 0; i--) {
                    var delegateItem = cardsList.itemAtIndex(i)
                    if (delegateItem && delegateItem.closeWindow) {
                        delegateItem.closeWindow()
                    } else {
                        Lipstick.compositor.closeClientForWindowId(switcherModel.windowId(i))
                    }
                }
            }
        }
    }

    Connections {
        target: Lipstick.compositor
        function onDisplayOff() {
            switcherRoot.close()
        }
    }

    Connections {
        target: lockScreen
        function onVisibleChanged() {
            if (LipstickSettings.lockscreenVisible) {
                switcherRoot.close()
            }
        }
    }
}
