import QtQuick
import QtQuick.Window
import Nemo
import Nemo.Controls
import org.nemomobile.lipstick
import org.nemomobile.glacier

Item {
    id: root
    width: parent.width
    height: parent.height

    property var launcherModel
    property var homescreenModel
    property var switcher
    property int columns: 4
    property int rows: 6
    // The scaling of glacier-settings (Display), as in the app drawer
    property real sizeFactor: Theme.dpScaleFactor
    property real dockTopY: height
    // The dock has a slot for each of its 4 apps and no more
    property bool dockFull: false

    signal openAppDrawer()
    signal iconDragStarted()
    signal iconDragEnded()
    signal moveIconToDock(string desktopFile)

    // An open folder keeps the vertical swipes: they scroll its apps and do not open the app drawer (MainScreen.qml)
    readonly property bool folderOpen: folderView.visible

    function closeFolder() {
        folderView.close()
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

    function desktopItemAt(centerX, centerY, excludeDesktopFile, excludeFolderId) {
        for (var i = 0; i < desktopRepeater.count; ++i) {
            var item = desktopRepeater.itemAt(i)
            if (!item || !item.visible) {
                continue
            }
            if (excludeDesktopFile && item.desktopFile === excludeDesktopFile) {
                continue
            }
            if (excludeFolderId && item.folderId === excludeFolderId) {
                continue
            }
            if (centerX >= item.x && centerX <= item.x + item.width
                    && centerY >= item.y && centerY <= item.y + item.height) {
                return item
            }
        }
        return null
    }

    Item {
        id: desktopArea
        anchors {
            top: parent.top
            left: parent.left
            right: parent.right
            bottom: parent.bottom
            topMargin: statusbar.height + Theme.itemSpacingLarge
            leftMargin: Theme.itemSpacingSmall
            rightMargin: Theme.itemSpacingSmall
            // Room for the dock, which is as wide as the shorter screen side
            bottomMargin: (Math.min(Screen.width, Screen.height) / 4) * 0.58 + Theme.itemSpacingLarge * 3
        }

        property real cellW: width / root.columns
        property real cellH: height / root.rows
        // In landscape the cells are wide and low: the label goes beside the icon, not below it
        property bool labelBeside: cellW > cellH * 2
        // As big as in the app drawer, but it and one line of its label fit in the cell
        property real iconSize: Math.min(Math.min(root.width, root.height) / 4 * 0.58 * root.sizeFactor,
                                         labelBeside ? iconBesideLabel : iconAboveLabel)
        property real iconBesideLabel: Math.min(cellH * 0.8, cellW / 3)
        property real iconAboveLabel: Math.min(cellW - Theme.itemSpacingSmall * 2,
                                               cellH - Theme.itemSpacingSmall * 2 - Theme.fontSizeSmall * 1.4)

        Repeater {
            id: desktopRepeater
            model: homescreenModel

            delegate: Item {
                id: desktopDelegate
                visible: model.location === "desktop" && model.page === 0 && (model.itemType === "app" || model.itemType === "folder")
                x: model.gridX * desktopArea.cellW
                y: model.gridY * desktopArea.cellH
                width: desktopArea.cellW * (model.widthCells > 0 ? model.widthCells : 1)
                height: desktopArea.cellH * (model.heightCells > 0 ? model.heightCells : 1)
                z: dragArea.dragging ? 10 : 1

                property var appObj: model.itemType === "app" ? root.findApp(model.desktopFile) : null
                property string desktopFile: String(model.desktopFile || "")
                property string itemType: String(model.itemType || "app")
                property string folderId: String(model.folderId || "")
                property string folderName: String(model.folderName || "")
                property string folderColor: String(model.folderColor || "")
                property var folderApps: model.folderApps ? model.folderApps : []
                property int gridX: model.gridX
                property int gridY: model.gridY
                property int page: model.page
                property bool dropTarget: false

                Behavior on x {
                    enabled: !dragArea.dragging
                    NumberAnimation { duration: 180; easing.type: Easing.OutQuad }
                }
                Behavior on y {
                    enabled: !dragArea.dragging
                    NumberAnimation { duration: 180; easing.type: Easing.OutQuad }
                }

                Item {
                    id: iconVisual
                    anchors.fill: parent
                    scale: dragArea.dragging ? 1.12 : (desktopDelegate.dropTarget ? 1.08 : 1.0)
                    Behavior on scale { NumberAnimation { duration: 120 } }

                    HomescreenAppIcon {
                        anchors.fill: parent
                        visible: desktopDelegate.itemType === "app"
                        appObj: desktopDelegate.appObj
                        iconSize: desktopArea.iconSize
                        showLabel: true
                        labelBeside: desktopArea.labelBeside
                        labelText: desktopDelegate.appObj ? desktopDelegate.appObj.title : ""
                    }

                    HomescreenFolderIcon {
                        anchors.fill: parent
                        visible: desktopDelegate.itemType === "folder"
                        launcherModel: root.launcherModel
                        folderName: desktopDelegate.folderName
                        folderColor: desktopDelegate.folderColor
                        folderApps: desktopDelegate.folderApps
                        iconSize: desktopArea.iconSize
                        showLabel: true
                        labelBeside: desktopArea.labelBeside
                    }

                    NemoIcon {
                        anchors.centerIn: parent
                        width: Math.min(Screen.width, Screen.height) / 4 * 0.68
                        height: width
                        source: Qt.resolvedUrl("../images/folder-shape.svg")
                        color: Theme.accentColor
                        opacity: desktopDelegate.dropTarget ? 0.18 : 0
                        visible: opacity > 0
                        Behavior on opacity { NumberAnimation { duration: 120 } }
                    }
                }

                MouseArea {
                    id: dragArea
                    anchors.fill: parent
                    property bool dragging: false
                    // Keep the touch once the icon is lifted: the pager would take it over as a page swipe
                    preventStealing: dragging
                    property real pressX: 0
                    property real pressY: 0
                    property real startX: 0
                    property real startY: 0

                    function clearDropTargets() {
                        for (var i = 0; i < desktopRepeater.count; ++i) {
                            var item = desktopRepeater.itemAt(i)
                            if (item) {
                                item.dropTarget = false
                            }
                        }
                    }

                    onPressed: function(mouse) {
                        var p = dragArea.mapToItem(desktopArea, mouse.x, mouse.y)
                        pressX = p.x
                        pressY = p.y
                        startX = desktopDelegate.x
                        startY = desktopDelegate.y
                    }

                    onClicked: {
                        if (dragging) {
                            return
                        }
                        if (desktopDelegate.itemType === "folder") {
                            folderView.open(desktopDelegate.folderId, desktopDelegate.folderName, desktopDelegate.folderColor, desktopDelegate.folderApps)
                            return
                        }
                        if (desktopDelegate.appObj) {
                            var winId = 0
                            if (root.switcher && root.switcher.switchModel && root.switcher.switchModel.windowIdForApp) {
                                winId = root.switcher.switchModel.windowIdForApp(desktopDelegate.appObj)
                            }
                            var p = dragArea.mapToItem(null, width / 2, height / 2)
                            if (Lipstick.compositor && Lipstick.compositor.setClickCoordinate) {
                                Lipstick.compositor.setClickCoordinate(Qt.point(p.x, p.y))
                            }
                            if (winId == 0 && !desktopDelegate.appObj.isLaunching) {
                                desktopDelegate.appObj.launchApplication()
                            } else if (winId != 0) {
                                Lipstick.compositor.windowToFront(winId)
                            }
                        }
                    }

                    onPressAndHold: {
                        dragging = true
                        desktopDelegate.z = 20
                        root.iconDragStarted()
                    }

                    onPositionChanged: function(mouse) {
                        if (!dragging) {
                            return
                        }
                        var p = dragArea.mapToItem(desktopArea, mouse.x, mouse.y)
                        desktopDelegate.x = startX + (p.x - pressX)
                        desktopDelegate.y = startY + (p.y - pressY)

                        clearDropTargets()
                        var centerX = desktopDelegate.x + desktopDelegate.width / 2
                        var centerY = desktopDelegate.y + desktopDelegate.height / 2
                        var target = root.desktopItemAt(centerX, centerY, desktopDelegate.desktopFile, desktopDelegate.folderId)
                        if (target && desktopDelegate.itemType === "app") {
                            if (target.itemType === "app" || target.itemType === "folder") {
                                target.dropTarget = true
                            }
                        }
                    }

                    onReleased: {
                        if (!dragging) {
                            return
                        }
                        dragging = false
                        desktopDelegate.z = 1
                        clearDropTargets()
                        // Before the model changes: a new folder resets the model and destroys this delegate
                        root.iconDragEnded()

                        var centerX = desktopDelegate.x + desktopDelegate.width / 2
                        var centerY = desktopDelegate.y + desktopDelegate.height / 2
                        var globalPos = desktopArea.mapToItem(root, centerX, centerY)

                        if (globalPos.y >= root.dockTopY && desktopDelegate.itemType === "app") {
                            if (root.dockFull) {
                                desktopDelegate.x = Qt.binding(function() { return model.gridX * desktopArea.cellW })
                                desktopDelegate.y = Qt.binding(function() { return model.gridY * desktopArea.cellH })
                                return
                            }
                            var dockName = desktopDelegate.desktopFile
                            root.moveIconToDock(dockName)
                            return
                        }

                        var target = root.desktopItemAt(centerX, centerY, desktopDelegate.desktopFile, desktopDelegate.folderId)
                        if (desktopDelegate.itemType === "app" && target && target.itemType === "app") {
                            homescreenModel.createDesktopFolder(desktopDelegate.desktopFile, target.desktopFile, target.gridX, target.gridY, target.page, qsTr("Folder"), Theme.accentColor)
                            return
                        }
                        if (desktopDelegate.itemType === "app" && target && target.itemType === "folder") {
                            homescreenModel.addAppToDesktopFolder(target.folderId, desktopDelegate.desktopFile)
                            return
                        }

                        var newGridX = Math.floor(centerX / desktopArea.cellW)
                        var newGridY = Math.floor(centerY / desktopArea.cellH)
                        if (newGridX < 0) newGridX = 0
                        if (newGridX > root.columns - 1) newGridX = root.columns - 1
                        if (newGridY < 0) newGridY = 0
                        if (newGridY > root.rows - 1) newGridY = root.rows - 1

                        if (desktopDelegate.itemType === "folder") {
                            homescreenModel.moveDesktopFolder(desktopDelegate.folderId, newGridX, newGridY, desktopDelegate.page)
                        } else {
                            homescreenModel.moveDesktopApp(desktopDelegate.desktopFile, newGridX, newGridY, desktopDelegate.page)
                        }
                        desktopDelegate.x = Qt.binding(function() { return model.gridX * desktopArea.cellW })
                        desktopDelegate.y = Qt.binding(function() { return model.gridY * desktopArea.cellH })
                    }

                    onCanceled: {
                        if (dragging) {
                            dragging = false
                            desktopDelegate.z = 1
                            clearDropTargets()
                            desktopDelegate.x = Qt.binding(function() { return model.gridX * desktopArea.cellW })
                            desktopDelegate.y = Qt.binding(function() { return model.gridY * desktopArea.cellH })
                            root.iconDragEnded()
                        }
                    }
                }
            }
        }
    }

    DesktopFolderView {
        id: folderView
        anchors.fill: parent
        launcherModel: root.launcherModel
        homescreenModel: root.homescreenModel
        switcher: root.switcher
    }
}
