import QtQuick
import QtQuick.Window
import Nemo
import Nemo.Controls
import org.nemomobile.lipstick
import org.nemomobile.glacier

import "../applauncher"

// The open folder: a panel over the dimmed screen. One view for the folders of the home screen (HomeDesktop.qml)
// and of the launcher (the app drawer and infinite scrolling). It lies in the launcher (AppLauncher.qml), so that
// its icons start, move and leave the folder as the icons of the launcher do.
Item {
    id: root
    parent: desktop
    z: 9999999999
    width: desktop.width
    height: desktop.height
    visible: opacity > 0
    opacity: 0

    // A launcher folder (LauncherFolderItem) or a home screen folder in the same form (HomeDesktop.qml): rows with
    // the app as "object", a title, move() and a parentFolder that takes an app dragged out. 0 when closed.
    property alias model: appsGrid.model
    property alias count: appsGrid.count
    property alias reorderItem: appsGrid.reorderItem
    // Only home screen folders have a color
    readonly property bool hasColor: model && model.folderColor !== undefined ? true : false
    readonly property string folderColor: hasColor && model.folderColor !== "" ? model.folderColor : "#4f8cff"

    signal contextMenuRequested(var appObject)

    function saveName() {
        if (model && nameField.text !== "" && nameField.text !== model.title) {
            model.title = nameField.text
        }
    }

    function closeFolder() {
        saveName()
        nameField.focus = false
        model = 0
    }

    onModelChanged: {
        if (model) {
            nameField.text = model.title
            nameField.focus = false
            opacity = 1
        } else {
            opacity = 0
        }
    }

    // The last app moved out dissolves the folder
    onCountChanged: {
        if (model && count == 0) {
            closeFolder()
        }
    }

    Behavior on opacity {
        NumberAnimation { duration: 180; easing.type: Easing.OutQuad }
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.backgroundColor
        opacity: 0.55 * root.opacity

        // A tap outside the panel closes the folder. The overlay takes the tap, so the icon under it does not start.
        MouseArea {
            anchors.fill: parent
            enabled: root.model ? true : false
            onClicked: root.closeFolder()
        }
    }

    Rectangle {
        id: panel
        width: Math.min(parent.width - Theme.itemSpacingHuge * 2, Theme.itemWidthExtraLarge * 2)
        // The margins of contentColumn
        height: Math.min(parent.height * 0.72, contentColumn.implicitHeight + Theme.itemSpacingLarge * 2)
        radius: Theme.dp(28)
        color: Theme.backgroundColor
        border.width: 1
        border.color: Qt.rgba(Theme.textColor.r, Theme.textColor.g, Theme.textColor.b, 0.08)
        anchors.centerIn: parent
        scale: 0.92 + (0.08 * root.opacity)
        opacity: root.opacity

        Behavior on scale {
            NumberAnimation { duration: 180; easing.type: Easing.OutQuad }
        }

        MouseArea {
            anchors.fill: parent
            onClicked: nameField.focus = false
        }

        Column {
            id: contentColumn
            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
                margins: Theme.itemSpacingLarge
            }
            spacing: Theme.itemSpacingMedium

            Row {
                width: parent.width
                spacing: Theme.itemSpacingSmall

                Rectangle {
                    id: folderColorDot
                    visible: root.hasColor
                    width: Theme.itemHeightSmall
                    height: width
                    radius: width / 2
                    color: root.folderColor
                    anchors.verticalCenter: parent.verticalCenter

                    Behavior on color { ColorAnimation { duration: 150 } }
                }

                TextField {
                    id: nameField
                    width: parent.width - closeBtn.width - parent.spacing
                           - (folderColorDot.visible ? folderColorDot.width + parent.spacing : 0)
                    placeholderText: qsTr("Folder name")
                    onAccepted: {
                        root.saveName()
                        focus = false
                    }
                    onEditingFinished: root.saveName()
                }

                IconButton {
                    id: closeBtn
                    width: Theme.itemHeightSmall
                    height: width
                    source: "image://theme/times"
                    anchors.verticalCenter: parent.verticalCenter
                    onClicked: root.closeFolder()
                }
            }

            Row {
                id: colorRow
                visible: root.hasColor
                spacing: Theme.itemSpacingSmall
                anchors.horizontalCenter: parent.horizontalCenter

                Repeater {
                    model: ["#4f8cff", "#34c759", "#ff9f0a", "#ff5e57", "#a78bfa", "#22c1c3"]

                    delegate: Rectangle {
                        width: Theme.itemHeightExtraSmall
                        height: width
                        radius: width / 2
                        color: modelData
                        border.width: root.folderColor === modelData ? 2 : 0
                        border.color: Theme.textColor
                        scale: root.folderColor === modelData ? 1.1 : 1.0

                        Behavior on scale { NumberAnimation { duration: 120 } }

                        MouseArea {
                            anchors.fill: parent
                            onClicked: root.model.folderColor = modelData
                        }
                    }
                }
            }

            GridView {
                id: appsGrid
                property Item reorderItem
                // An app dropped on another one does not make a folder in a folder
                property bool isRootFolder: false
                property int folderIndex: -1
                property bool onUninstall: false

                width: parent.width
                // The icons of the app drawer (AppLauncher.qml) in cells 1.3 icons wide: 4 in a row at the scaling 1
                property int columns: Math.max(1, Math.floor(width / (appLauncher.iconSize * 1.3)))
                cellWidth: width / columns
                cellHeight: appLauncher.iconSize + Theme.itemSpacingMedium + Theme.fontSizeSmall * 2.6
                // A big folder scrolls
                height: Math.min(root.height * 0.42, cellHeight * Math.max(1, Math.ceil(count / columns)))
                cacheBuffer: contentHeight > 0 ? contentHeight : 0
                clip: true
                interactive: contentHeight > height

                // The grid takes the taps on its free cells from the panel: they close the folder
                TapHandler {
                    onTapped: function(eventPoint) {
                        var pos = eventPoint.position
                        if (!appsGrid.itemAt(pos.x + appsGrid.contentX, pos.y + appsGrid.contentY)) {
                            root.closeFolder()
                        }
                    }
                }

                delegate: LauncherItemDelegate {
                    property QtObject modelData: model
                    property int cellIndex: index
                    parent: appsGrid
                    parentItem: appsGrid
                    width: appsGrid.cellWidth
                    height: appsGrid.cellHeight
                    isFolder: model.object.type == LauncherModel.Folder
                    source: model.object.iconId == "" || isFolder
                            ? "/usr/share/glacier-home/qml/theme/default-icon.png"
                            : (model.object.iconId.indexOf("/") == 0 ? "file://" : "image://theme/")
                              + model.object.iconId
                    iconCaption.text: model.object.title
                    iconCaption.color: Theme.textColor
                    folderModel: appsGrid.model
                    onContextMenuRequested: root.contextMenuRequested(model.object)
                    onLaunched: root.closeFolder()
                }
            }
        }
    }
}
