import QtQuick
import Nemo
import Nemo.Controls

Item {
    id: root

    property var launcherModel
    property string folderName: ""
    property string folderColor: "#4f8cff"
    property var folderApps: []
    property real iconSize: width * 0.58
    property bool showLabel: true
    // In a wide and low cell the label goes right of the icon
    property bool labelBeside: false

    function findApp(desktopFile) {
        if (!launcherModel) {
            return null
        }
        var name = String(desktopFile).split("/").pop()
        // All apps, also the ones in launcher folders
        var apps = launcherModel.allItems
        for (var i = 0; i < apps.itemCount; ++i) {
            var item = apps.get(i)
            if (!item) {
                continue
            }
            var appObj = item.object ? item.object : item
            var filePath = appObj.filePath ? String(appObj.filePath) : ""
            if (filePath.indexOf(name) !== -1) {
                return appObj
            }
        }
        return null
    }

    Item {
        id: folderBg
        // Not anchors: a switch between left and horizontalCenter anchors would set the width
        x: labelBeside ? Theme.itemSpacingSmall : (parent.width - width) / 2
        y: showLabel && !labelBeside ? Theme.itemSpacingSmall : (parent.height - height) / 2
        width: iconSize
        height: width

        NemoIcon {
            anchors.fill: parent
            source: Qt.resolvedUrl("../images/folder-shape.svg")
            color: root.folderColor && root.folderColor !== "" ? root.folderColor : Theme.accentColor
            opacity: 0.9

            Behavior on color {
                ColorAnimation { duration: 180 }
            }
        }

        Grid {
            id: miniGrid
            anchors.centerIn: parent
            readonly property int shownCount: Math.min(root.folderApps.length, root.folderApps.length <= 4 ? 4 : 9)
            readonly property int cols: root.folderApps.length <= 4 ? 2 : 3
            columns: cols
            spacing: cols === 2 ? Theme.itemSpacingSmall : Theme.itemSpacingExtraSmall

            Repeater {
                model: miniGrid.shownCount

                delegate: Item {
                    property var appObj: root.findApp(root.folderApps[index])
                    width: miniGrid.cols === 2 ? folderBg.width * 0.30 : folderBg.width * 0.20
                    height: width

                    Image {
                        id: miniIcon
                        anchors.fill: parent
                        source: appObj && appObj.iconId ? (appObj.iconId.indexOf("/") === 0 ? "file://" + appObj.iconId : "image://theme/" + appObj.iconId) : ""
                        fillMode: Image.PreserveAspectFit
                        asynchronous: true
                        visible: status === Image.Ready
                    }

                    NemoIcon {
                        anchors.centerIn: parent
                        width: parent.width * 0.7
                        height: width
                        source: "image://theme/application-x-executable"
                        color: Theme.textColor
                        visible: !miniIcon.visible
                    }
                }
            }
        }
    }

    Text {
        id: iconLabel
        visible: root.showLabel
        anchors {
            top: labelBeside ? parent.top : folderBg.bottom
            topMargin: labelBeside ? 0 : Theme.itemSpacingSmall
            // A second line only if it fits in the cell, else the first line is elided
            bottom: parent.bottom
        }
        width: labelBeside ? parent.width - folderBg.width - Theme.itemSpacingSmall * 3
                           : parent.width - Theme.itemSpacingSmall
        x: labelBeside ? folderBg.x + folderBg.width + Theme.itemSpacingSmall : (parent.width - width) / 2
        color: Theme.textColor
        font.pixelSize: Theme.fontSizeLarge
        horizontalAlignment: labelBeside ? Text.AlignLeft : Text.AlignHCenter
        verticalAlignment: labelBeside ? Text.AlignVCenter : Text.AlignTop
        elide: Text.ElideRight
        wrapMode: Text.WordWrap
        maximumLineCount: 2
        text: root.folderName
    }
}
