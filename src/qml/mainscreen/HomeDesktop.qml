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
    property real dockTopY: height

    signal openAppDrawer()
    signal iconDragStarted()
    signal iconDragEnded()
    signal moveIconToDock(string desktopFile)

    function findApp(desktopFile) {
        if (!launcherModel) {
            return null
        }
        var name = String(desktopFile).split("/").pop()
        for (var i = 0; i < launcherModel.itemCount; ++i) {
            var item = launcherModel.get(i)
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
        id: desktopArea
        anchors {
            top: parent.top
            left: parent.left
            right: parent.right
            bottom: parent.bottom
            topMargin: statusbar.height + Theme.itemSpacingLarge
            leftMargin: Theme.itemSpacingSmall
            rightMargin: Theme.itemSpacingSmall
            bottomMargin: (width / 4) * 0.58 + Theme.itemSpacingLarge * 3
        }

        property real cellW: width / root.columns
        property real cellH: height / root.rows

        Repeater {
            model: homescreenModel

            delegate: Item {
                id: desktopDelegate
                visible: model.location === "desktop" && model.itemType === "app" && model.page === 0
                x: model.gridX * desktopArea.cellW
                y: model.gridY * desktopArea.cellH
                width: desktopArea.cellW * (model.widthCells > 0 ? model.widthCells : 1)
                height: desktopArea.cellH * (model.heightCells > 0 ? model.heightCells : 1)
                z: dragArea.dragging ? 10 : 1

                property var appObj: root.findApp(model.desktopFile)
                property string desktopFile: String(model.desktopFile)
                property int gridX: model.gridX
                property int gridY: model.gridY
                property int page: model.page

                Item {
                    id: iconVisual
                    anchors.fill: parent
                    scale: dragArea.dragging ? 1.12 : 1.0
                    Behavior on scale { NumberAnimation { duration: 120 } }

                    HomescreenAppIcon {
                        anchors.fill: parent
                        appObj: desktopDelegate.appObj
                        iconSize: Math.min(Screen.width, Screen.height) / 4 * 0.58
                        showLabel: true
                        labelText: desktopDelegate.appObj ? desktopDelegate.appObj.title : ""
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

                    onPressed: function(mouse) {
                        var p = dragArea.mapToItem(desktopArea, mouse.x, mouse.y)
                        pressX = p.x
                        pressY = p.y
                        startX = desktopDelegate.x
                        startY = desktopDelegate.y
                    }

                    onClicked: {
                        if (!dragging && desktopDelegate.appObj) {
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
                    }

                    onReleased: {
                        if (!dragging) {
                            return
                        }
                        dragging = false
                        desktopDelegate.z = 1

                        var centerX = desktopDelegate.x + desktopDelegate.width / 2
                        var centerY = desktopDelegate.y + desktopDelegate.height / 2
                        var globalPos = desktopArea.mapToItem(root, centerX, centerY)

                        if (globalPos.y >= root.dockTopY) {
                            var name = desktopDelegate.desktopFile
                            root.iconDragEnded()
                            root.moveIconToDock(name)
                            return
                        }

                        var newGridX = Math.floor(centerX / desktopArea.cellW)
                        var newGridY = Math.floor(centerY / desktopArea.cellH)
                        if (newGridX < 0) newGridX = 0
                        if (newGridX > root.columns - 1) newGridX = root.columns - 1
                        if (newGridY < 0) newGridY = 0
                        if (newGridY > root.rows - 1) newGridY = root.rows - 1

                        homescreenModel.moveDesktopApp(desktopDelegate.desktopFile, newGridX, newGridY, desktopDelegate.page)
                        desktopDelegate.x = Qt.binding(function() { return model.gridX * desktopArea.cellW })
                        desktopDelegate.y = Qt.binding(function() { return model.gridY * desktopArea.cellH })
                        root.iconDragEnded()
                    }

                    onCanceled: {
                        if (dragging) {
                            dragging = false
                            desktopDelegate.z = 1
                            desktopDelegate.x = Qt.binding(function() { return model.gridX * desktopArea.cellW })
                            desktopDelegate.y = Qt.binding(function() { return model.gridY * desktopArea.cellH })
                            root.iconDragEnded()
                        }
                    }
                }
            }
        }
    }
}
