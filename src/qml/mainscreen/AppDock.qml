import QtQuick
import QtQuick.Window
import Nemo
import Nemo.Controls
import org.nemomobile.lipstick

Rectangle {
    id: root

    property var launcherModel
    property var switcher
    property var dockApps: [
        "glacier-dialer.desktop",
        "glacier-messages.desktop",
        "glacier-browser.desktop",
        "glacier-camera.desktop"
    ]

    signal removeRequested(string desktopFile)
    signal moveRequested(int fromIndex, int toIndex)
    signal orderChanged(var apps)
    signal appDraggedOut(string desktopFile, real x, real y)
    signal dragStarted()
    signal dragEnded()

    property int draggingIndex: -1
    property int targetIndex: -1
    property bool draggingActive: false
    property real dragOffset: 0
    property real dragOffsetY: 0
    property bool draggedOut: false

    function syncModel() {
        if (draggingActive) {
            return
        }
        dockModel.clear()
        for (var i = 0; i < dockApps.length; ++i) {
            dockModel.append({ "desktopFile": String(dockApps[i]) })
        }
    }

    function currentOrder() {
        var apps = []
        for (var i = 0; i < dockModel.count; ++i) {
            apps.push(dockModel.get(i).desktopFile)
        }
        return apps
    }

    Component.onCompleted: syncModel()
    onDockAppsChanged: syncModel()

    function findApp(desktopFile) {
        if (!launcherModel) {
            return null
        }
        // All apps, also the ones in launcher folders
        var apps = launcherModel.allItems
        for (var i = 0; i < apps.itemCount; ++i) {
            var item = apps.get(i)
            if (!item) {
                continue
            }
            var appObj = item.object ? item.object : item
            var filePath = appObj.filePath ? String(appObj.filePath) : ""
            if (filePath.indexOf(desktopFile) !== -1) {
                return appObj
            }
        }
        return null
    }

    readonly property real referenceWidth: Math.min(Screen.width, Screen.height)
    // The scaling of glacier-settings (Display), as on the home screen and in the app drawer
    property real sizeFactor: Theme.dpScaleFactor
    // As big as in the app drawer, but the 4 icons stay in one row
    readonly property real iconSize: Math.min((referenceWidth / 4) * 0.58 * sizeFactor,
                                              width / 4 - Theme.itemSpacingSmall)
    height: iconSize + Theme.itemSpacingLarge * 2
    radius: Theme.dp(28)
    color: "transparent"
    border.width: 0
    border.color: "transparent"

    ListModel {
        id: dockModel
    }

    Item {
        id: dockRow
        anchors.fill: parent
        clip: false

        Repeater {
            id: dockRepeater
            model: dockModel

            delegate: Item {
                id: dockDelegate
                width: dockRow.width / 4
                height: dockRow.height

                property string desktopFile: model.desktopFile
                property var appObj: (root.launcherModel && root.launcherModel.itemCount >= 0) ? root.findApp(desktopFile) : null
                property bool dragging: root.draggingActive && root.draggingIndex === index
                property real slotWidth: dockRow.width / 4
                property real baseX: index * slotWidth
                property real shiftX: {
                    if (!root.draggingActive || root.draggingIndex < 0 || root.targetIndex < 0) {
                        return 0
                    }
                    if (index === root.draggingIndex) {
                        return 0
                    }
                    if (root.draggingIndex < root.targetIndex && index > root.draggingIndex && index <= root.targetIndex) {
                        return -slotWidth
                    }
                    if (root.draggingIndex > root.targetIndex && index >= root.targetIndex && index < root.draggingIndex) {
                        return slotWidth
                    }
                    return 0
                }

                x: dragging ? baseX + root.dragOffset : baseX + shiftX
                y: dragging ? root.dragOffsetY : 0
                z: dragging ? 10 : 1

                Behavior on x {
                    enabled: !dockDelegate.dragging
                    NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
                }

                Item {
                    id: iconVisual
                    width: parent.width
                    height: parent.height
                    scale: dockDelegate.dragging ? 1.12 : 1.0
                    Behavior on scale { NumberAnimation { duration: 120 } }

                    HomescreenAppIcon {
                        anchors.fill: parent
                        appObj: dockDelegate.appObj
                        iconSize: root.iconSize
                        showLabel: false
                    }
                }

                MouseArea {
                    id: iconMouse
                    anchors.fill: parent
                    property real pressRootX: 0
                    property real pressRootY: 0

                    onPressed: function(mouse) {
                        var p = iconMouse.mapToItem(dockRow, mouse.x, mouse.y)
                        pressRootX = p.x
                        pressRootY = p.y
                    }

                    onClicked: {
                        if (!root.draggingActive && dockDelegate.appObj) {
                            var winId = 0
                            if (root.switcher && root.switcher.switchModel && root.switcher.switchModel.windowIdForApp) {
                                winId = root.switcher.switchModel.windowIdForApp(dockDelegate.appObj)
                            }
                            var p = iconMouse.mapToItem(null, width / 2, height / 2)
                            if (Lipstick.compositor && Lipstick.compositor.setClickCoordinate) {
                                Lipstick.compositor.setClickCoordinate(Qt.point(p.x, p.y))
                            }
                            if (winId == 0 && !dockDelegate.appObj.isLaunching) {
                                dockDelegate.appObj.launchApplication()
                            } else if (winId != 0) {
                                Lipstick.compositor.windowToFront(winId)
                            }
                        }
                    }

                    onPressAndHold: {
                        root.draggingActive = true
                        root.draggingIndex = index
                        root.targetIndex = index
                        root.dragOffset = 0
                        root.dragOffsetY = 0
                        root.draggedOut = false
                        root.dragStarted()
                    }

                    onPositionChanged: function(mouse) {
                        if (!root.draggingActive || root.draggingIndex !== index) {
                            return
                        }

                        var p = iconMouse.mapToItem(dockRow, mouse.x, mouse.y)
                        root.dragOffset = p.x - pressRootX
                        root.dragOffsetY = p.y - pressRootY

                        if (root.dragOffsetY < -dockDelegate.height * 0.8) {
                            root.draggedOut = true
                            return
                        } else {
                            root.draggedOut = false
                        }

                        var slotWidth = dockDelegate.slotWidth
                        var iconWidth = slotWidth * 0.58
                        var iconLeftInSlot = (slotWidth - iconWidth) / 2
                        var draggedLeft = dockDelegate.baseX + root.dragOffset + iconLeftInSlot
                        var draggedRight = draggedLeft + iconWidth
                        var nextTarget = root.targetIndex

                        while (nextTarget < dockModel.count - 1) {
                            var nextIndex = nextTarget + 1
                            var nextLeft = nextIndex * slotWidth + iconLeftInSlot
                            var overlap = draggedRight - nextLeft
                            if (overlap >= iconWidth / 4) {
                                nextTarget = nextTarget + 1
                            } else {
                                break
                            }
                        }

                        while (nextTarget > 0) {
                            var prevIndex = nextTarget - 1
                            var prevRight = prevIndex * slotWidth + iconLeftInSlot + iconWidth
                            var overlapLeft = prevRight - draggedLeft
                            if (overlapLeft >= iconWidth / 4) {
                                nextTarget = nextTarget - 1
                            } else {
                                break
                            }
                        }

                        if (nextTarget < 0) {
                            nextTarget = 0
                        }
                        if (nextTarget > dockModel.count - 1) {
                            nextTarget = dockModel.count - 1
                        }

                        if (nextTarget !== root.targetIndex) {
                            root.targetIndex = nextTarget
                        }
                    }

                    onReleased: {
                        if (!root.draggingActive || root.draggingIndex !== index) {
                            return
                        }

                        var from = root.draggingIndex
                        var to = root.targetIndex
                        var fileName = String(model.desktopFile)
                        var wasDraggedOut = root.draggedOut
                        var dropX = dockDelegate.baseX + root.dragOffset + (dockDelegate.slotWidth / 2)
                        var dropY = root.dragOffsetY

                        root.draggingActive = false
                        root.draggingIndex = -1
                        root.targetIndex = -1
                        root.dragOffset = 0
                        root.dragOffsetY = 0
                        root.draggedOut = false

                        if (wasDraggedOut) {
                            var remaining = root.currentOrder()
                            if (from >= 0 && from < remaining.length) {
                                remaining.splice(from, 1)
                            }
                            root.dragEnded()
                            root.appDraggedOut(fileName, dropX, dropY)
                            root.orderChanged(remaining)
                            return
                        }

                        if (from >= 0 && to >= 0 && from !== to && from < dockModel.count) {
                            dockModel.move(from, to, 1)
                        }

                        root.dragEnded()
                        root.orderChanged(root.currentOrder())
                    }

                    onCanceled: {
                        if (root.draggingActive && root.draggingIndex === index) {
                            root.draggingActive = false
                            root.draggingIndex = -1
                            root.targetIndex = -1
                            root.dragOffset = 0
                            root.dragOffsetY = 0
                            root.draggedOut = false
                            root.syncModel()
                            root.dragEnded()
                        }
                    }
                }
            }
        }
    }
}
