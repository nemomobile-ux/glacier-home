import QtQuick
import Nemo
import Nemo.Controls

Item {
    id: root

    property var appObj: null
    property real iconSize: width * 0.58
    property bool showLabel: false
    property alias labelText: iconLabel.text

    Image {
        id: appIcon
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: showLabel ? parent.top : undefined
        anchors.verticalCenter: showLabel ? undefined : parent.verticalCenter
        anchors.topMargin: showLabel ? Theme.itemSpacingSmall : 0
        width: iconSize
        height: width
        source: root.appObj && root.appObj.iconId ? (root.appObj.iconId.indexOf("/") === 0 ? "file://" + root.appObj.iconId : "image://theme/" + root.appObj.iconId) : ""
        fillMode: Image.PreserveAspectFit
        asynchronous: true
        visible: status === Image.Ready
    }

    NemoIcon {
        anchors.centerIn: appIcon
        width: appIcon.width * 0.6
        height: width
        source: "image://theme/application-x-executable"
        color: Theme.textColor
        visible: !appIcon.visible
    }

    Spinner {
        anchors.centerIn: appIcon
        width: appIcon.width / 2
        height: width
        enabled: root.appObj ? root.appObj.isLaunching : false
    }

    Text {
        id: iconLabel
        visible: root.showLabel
        anchors {
            top: appIcon.bottom
            topMargin: Theme.itemSpacingSmall
            horizontalCenter: parent.horizontalCenter
            // A second line only if it fits in the cell, else the first line is elided
            bottom: parent.bottom
        }
        width: parent.width - Theme.itemSpacingSmall
        color: Theme.textColor
        font.pixelSize: Theme.fontSizeSmall
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
        wrapMode: Text.WordWrap
        maximumLineCount: 2
    }
}
