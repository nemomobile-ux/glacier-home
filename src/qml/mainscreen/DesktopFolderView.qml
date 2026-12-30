import QtQuick
import QtQuick.Window
import Nemo
import Nemo.Controls
import org.nemomobile.lipstick
import org.nemomobile.glacier

Item {
    id: root
    anchors.fill: parent
    visible: opacity > 0
    opacity: 0
    z: 999

    property var launcherModel
    property var homescreenModel
    property var switcher
    property string folderId: ""
    property string folderName: ""
    property string folderColor: "#4f8cff"
    property var folderApps: []

    signal closed()

    function open(id, name, color, apps) {
        folderId = id
        folderName = name
        folderColor = color && color !== "" ? color : "#4f8cff"
        folderApps = apps ? apps.slice() : []
        nameField.text = folderName
        nameField.focus = false
        opacity = 1
    }

    function close() {
        nameField.focus = false
        if (folderId && homescreenModel && nameField.text !== "" && nameField.text !== folderName) {
            homescreenModel.renameDesktopFolder(folderId, nameField.text)
            folderName = nameField.text
        }
        opacity = 0
        closed()
    }

    function refreshFolder() {
        if (!folderId || !homescreenModel) {
            folderApps = []
            return
        }
        var apps = homescreenModel.desktopFolderApps(folderId)
        folderApps = apps ? apps : []
        if (folderApps.length < 2) {
            close()
        }
    }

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

    Behavior on opacity {
        NumberAnimation { duration: 180; easing.type: Easing.OutQuad }
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.backgroundColor
        opacity: 0.55 * root.opacity

        MouseArea {
            anchors.fill: parent
            enabled: root.opacity > 0
            onClicked: root.close()
        }
    }

    Rectangle {
        id: panel
        width: Math.min(parent.width - Theme.itemSpacingHuge * 2, Theme.itemWidthExtraLarge * 2)
        height: Math.min(parent.height * 0.72, contentColumn.implicitHeight + Theme.itemSpacingHuge * 2)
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
                    width: Theme.itemHeightSmall
                    height: width
                    radius: width / 2
                    color: root.folderColor
                    anchors.verticalCenter: parent.verticalCenter

                    Behavior on color { ColorAnimation { duration: 150 } }
                }

                TextField {
                    id: nameField
                    width: parent.width - folderColorDot.width - closeBtn.width - Theme.itemSpacingSmall * 2
                    text: root.folderName
                    placeholderText: qsTr("Folder name")
                    onAccepted: {
                        if (root.folderId && homescreenModel) {
                            homescreenModel.renameDesktopFolder(root.folderId, text)
                            root.folderName = text
                        }
                        focus = false
                    }
                    onEditingFinished: {
                        if (root.folderId && homescreenModel && text !== "") {
                            homescreenModel.renameDesktopFolder(root.folderId, text)
                            root.folderName = text
                        }
                    }
                }

                IconButton {
                    id: closeBtn
                    width: Theme.itemHeightSmall
                    height: width
                    source: "image://theme/times"
                    anchors.verticalCenter: parent.verticalCenter
                    onClicked: root.close()
                }
            }

            Row {
                id: colorRow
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
                            onClicked: {
                                root.folderColor = modelData
                                if (root.folderId && homescreenModel) {
                                    homescreenModel.setDesktopFolderColor(root.folderId, modelData)
                                }
                            }
                        }
                    }
                }
            }

            GridView {
                id: appsGrid
                width: parent.width
                height: Math.min(root.height * 0.42, cellHeight * Math.max(2, Math.ceil(root.folderApps.length / 4)))
                cellWidth: width / 4
                cellHeight: cellWidth + Theme.fontSizeSmall * 3
                model: root.folderApps
                clip: true
                interactive: contentHeight > height

                delegate: Item {
                    width: appsGrid.cellWidth
                    height: appsGrid.cellHeight

                    property string desktopFile: String(modelData)
                    property var appObj: root.findApp(desktopFile)

                    HomescreenAppIcon {
                        anchors.fill: parent
                        anchors.margins: Theme.itemSpacingSmall
                        appObj: parent.appObj
                        iconSize: Math.min(width, height) * 0.55
                        showLabel: true
                        labelText: parent.appObj ? parent.appObj.title : String(modelData).replace(/\.desktop$/, "")
                    }

                    MouseArea {
                        anchors.fill: parent
                        onClicked: {
                            if (appObj) {
                                var winId = 0
                                if (root.switcher && root.switcher.switchModel && root.switcher.switchModel.windowIdForApp) {
                                    winId = root.switcher.switchModel.windowIdForApp(appObj)
                                }
                                if (winId === 0 && !appObj.isLaunching) {
                                    appObj.launchApplication()
                                } else if (winId !== 0) {
                                    Lipstick.compositor.windowToFront(winId)
                                }
                                root.close()
                            }
                        }
                        onPressAndHold: {
                            if (root.folderId && homescreenModel) {
                                homescreenModel.removeAppFromDesktopFolder(root.folderId, desktopFile)
                                root.refreshFolder()
                            }
                        }
                    }
                }
            }

            Label {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                font.pixelSize: Theme.fontSizeTiny
                color: Theme.textColor
                opacity: 0.6
                text: qsTr("Hold app icon to remove from folder")
                wrapMode: Text.WordWrap
            }
        }
    }
}
