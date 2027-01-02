import QtQuick
import Nemo
import Nemo.Controls

Item {
    id: root

    property var appObj: null
    property real iconSize: width * 0.58
    property bool showLabel: false
    // In a wide and low cell the label goes right of the icon
    property bool labelBeside: false
    property alias labelText: iconLabel.text

    Image {
        id: appIcon
        // Not anchors: a switch between left and horizontalCenter anchors would set the width
        x: labelBeside ? Theme.itemSpacingSmall : (parent.width - width) / 2
        y: showLabel && !labelBeside ? Theme.itemSpacingSmall : (parent.height - height) / 2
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
            top: labelBeside ? parent.top : appIcon.bottom
            topMargin: labelBeside ? 0 : Theme.itemSpacingSmall
            // A second line only if it fits in the cell, else the first line is elided
            bottom: parent.bottom
        }
        width: labelBeside ? parent.width - appIcon.width - Theme.itemSpacingSmall * 3
                           : parent.width - Theme.itemSpacingSmall
        x: labelBeside ? appIcon.x + appIcon.width + Theme.itemSpacingSmall : (parent.width - width) / 2
        color: Theme.textColor
        font.pixelSize: Theme.fontSizeLarge
        horizontalAlignment: labelBeside ? Text.AlignLeft : Text.AlignHCenter
        verticalAlignment: labelBeside ? Text.AlignVCenter : Text.AlignTop
        elide: Text.ElideRight
        wrapMode: Text.WordWrap
        maximumLineCount: 2
    }
}
