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
    // The scaling of glacier-settings (Display), as in the app drawer
    property real sizeFactor: Theme.dpScaleFactor
    // As in the app drawer: at the scaling 1 a cell is a quarter of the shorter screen side
    readonly property int cellSize: Math.max(1, Math.floor(Math.min(width, height) / 4 * sizeFactor))
    readonly property int columns: Math.max(1, Math.floor(Math.max(desktopArea.width, Math.min(width, height))
                                                          / cellSize))
    // The rows of the app drawer that fit, or more when the icons need them
    readonly property int fittingRows: Math.max(1, Math.floor(desktopArea.height / (cellSize * 0.58
                                                + Theme.itemSpacingMedium + Theme.fontSizeSmall * 2.6)))
    readonly property int rows: Math.max(fittingRows, Math.ceil(shownCount / columns))
    // The stored positions are cells of the portrait grid at the scaling 1, which has 4 columns. The desktop shows
    // the icons in the same reading order in its own columns.
    readonly property int storedColumns: 4
    property int shownCount: 0
    // The shown cell of each icon, by its key
    property var shownCells: ({})
    property real dockTopY: height
    // The dock has a slot for each of its 4 apps and no more
    property bool dockFull: false

    // The launcher (AppLauncher.qml): its folder view shows the home screen folders too
    property var launcher

    signal openAppDrawer()
    signal iconDragStarted()
    signal iconDragEnded()
    signal moveIconToDock(string desktopFile)
    // An app dragged out of a folder: it goes back on the home screen
    signal moveIconOutOfFolder(string desktopFile)

    // An open folder keeps the vertical swipes: they scroll its apps and do not open the app drawer (MainScreen.qml)
    readonly property bool folderOpen: launcher ? launcher.folderOpen : false

    function closeFolder() {
        if (launcher && openFolderModel.folderId !== "") {
            launcher.closeFolder()
        }
        openFolderModel.folderId = ""
    }

    function openFolder(folderId, folderName, folderColor, folderApps) {
        openFolderModel.folderId = ""
        openFolderModel.clear()
        for (var i = 0; i < folderApps.length; ++i) {
            var app = findApp(folderApps[i])
            if (app) {
                openFolderModel.append({ "object": app, "desktopFile": String(folderApps[i]) })
            }
        }
        openFolderModel.title = folderName
        openFolderModel.folderColor = folderColor
        openFolderModel.folderId = folderId
        launcher.openFolder(openFolderModel)
    }

    function moveAppOutOfFolder(app) {
        var folderId = openFolderModel.folderId
        for (var i = 0; i < openFolderModel.count; ++i) {
            if (openFolderModel.get(i).object === app) {
                var desktopFile = openFolderModel.get(i).desktopFile
                openFolderModel.remove(i)
                homescreenModel.removeAppFromDesktopFolder(folderId, desktopFile)
                root.moveIconOutOfFolder(desktopFile)
                break
            }
        }
        // With one app left the folder is gone from the home screen
        if (openFolderModel.count < 2) {
            closeFolder()
        }
    }

    // Closed in the folder view (a tap outside, a launch): the home screen folder is no longer open
    Connections {
        target: launcher
        function onFolderOpenChanged() {
            if (!launcher.folderOpen) {
                openFolderModel.folderId = ""
            }
        }
    }

    // An app moved inside the open folder (DesktopFolderView.qml): keep the new order
    Connections {
        target: openFolderModel
        function onRowsMoved() {
            var desktopFiles = []
            for (var i = 0; i < openFolderModel.count; ++i) {
                desktopFiles.push(openFolderModel.get(i).desktopFile)
            }
            homescreenModel.setDesktopFolderOrder(openFolderModel.folderId, desktopFiles)
        }
    }

    // The open home screen folder in the form of a launcher folder (DesktopFolderView.qml): rows with the app as
    // "object", a title and a color
    ListModel {
        id: openFolderModel
        property string folderId: ""
        property string title: ""
        property string folderColor: ""
        // The folder view writes the name and the color
        onTitleChanged: {
            if (folderId !== "" && title !== "") {
                homescreenModel.renameDesktopFolder(folderId, title)
            }
        }
        onFolderColorChanged: {
            if (folderId !== "") {
                homescreenModel.setDesktopFolderColor(folderId, folderColor)
            }
        }
        // The folder view moves an app dragged out of the folder into the parent folder
        property QtObject parentFolder: QtObject {
            function indexOf(folder) {
                return 0
            }
            function moveToFolder(app, folder, index) {
                // Later: the icon of the dragged app is still in its release handler
                Qt.callLater(root.moveAppOutOfFolder, app)
            }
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

    // Icons keep their cell in reading order. When they do not fit, the last ones move back just enough.
    function updateCells() {
        var shown = []
        for (var i = 0; i < desktopRepeater.count; ++i) {
            var item = desktopRepeater.itemAt(i)
            if (item && item.shown) {
                shown.push(item)
            }
        }
        shown.sort(function(a, b) { return a.storedCell - b.storedCell })
        var next = columns * Math.max(fittingRows, Math.ceil(shown.length / columns))
        var cells = {}
        for (var j = shown.length - 1; j >= 0; --j) {
            next = Math.min(shown[j].storedCell, next - 1)
            cells[shown[j].key] = next
        }
        shownCount = shown.length
        shownCells = cells
    }

    function storeCell(item, cell) {
        var gridX = cell % storedColumns
        var gridY = Math.floor(cell / storedColumns)
        if (item.itemType === "folder") {
            homescreenModel.moveDesktopFolder(item.folderId, gridX, gridY, item.page)
        } else {
            homescreenModel.moveDesktopApp(item.desktopFile, gridX, gridY, item.page)
        }
    }

    // An icon moved by hand: the icons that do not show in their stored cells are stored where they are seen
    function storeShownCells() {
        var moved = []
        for (var i = 0; i < desktopRepeater.count; ++i) {
            var item = desktopRepeater.itemAt(i)
            if (item && item.shown && item.cell !== item.storedCell) {
                moved.push(item)
            }
        }
        for (var j = 0; j < moved.length; ++j) {
            storeCell(moved[j], moved[j].cell)
        }
    }

    // The first shown cell from the cell `from` on that has no icon
    function freeCellFrom(from) {
        var used = {}
        for (var i = 0; i < desktopRepeater.count; ++i) {
            var item = desktopRepeater.itemAt(i)
            if (item && item.shown) {
                used[item.cell] = true
            }
        }
        var cell = Math.max(0, from)
        while (used[cell]) {
            ++cell
        }
        return cell
    }

    // A new app goes into a shown cell and is stored as a drag stores it
    function addAppInCell(desktopFile, cell) {
        storeShownCells()
        homescreenModel.addDesktopApp(desktopFile, cell % storedColumns, Math.floor(cell / storedColumns), 0)
    }

    // "Add to home screen": the first free cell
    function addApp(desktopFile) {
        addAppInCell(desktopFile, freeCellFrom(0))
    }

    // A drop at x, y of the desktop: the cell under the finger, or the next free one
    function addAppAt(desktopFile, x, y) {
        var column = Math.max(0, Math.min(columns - 1, Math.floor((x - desktopArea.x) / desktopArea.cellW)))
        var row = Math.max(0, Math.min(rows - 1, Math.floor((y - desktopArea.y) / desktopArea.cellH)))
        addAppInCell(desktopFile, freeCellFrom(row * columns + column))
    }

    onColumnsChanged: Qt.callLater(updateCells)
    onFittingRowsChanged: Qt.callLater(updateCells)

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
            // Room for the dock
            bottomMargin: root.height - root.dockTopY
        }

        property real cellW: width / root.columns
        property real cellH: height / root.rows
        // In landscape the cells are wide and low: the label goes beside the icon, not below it
        property bool labelBeside: cellW > cellH * 2
        // As big as in the app drawer, but it and one line of its label fit in the cell
        property real iconSize: Math.min(Math.min(root.width, root.height) / 4 * 0.58 * root.sizeFactor,
                                         labelBeside ? iconBesideLabel : iconAboveLabel)
        property real iconBesideLabel: Math.min(cellH * 0.8, cellW / 2)
        property real iconAboveLabel: Math.min(cellW - Theme.itemSpacingSmall * 2,
                                               cellH - Theme.itemSpacingSmall * 2 - Theme.fontSizeLarge * 1.4)

        Repeater {
            id: desktopRepeater
            model: homescreenModel

            delegate: Item {
                id: desktopDelegate
                property bool shown: model.location === "desktop" && model.page === 0 && (model.itemType === "app" || model.itemType === "folder")
                visible: shown
                property int storedCell: model.gridY * root.storedColumns + model.gridX
                property string key: itemType === "folder" ? "folder " + folderId : desktopFile
                property int cell: root.shownCells[key] !== undefined ? root.shownCells[key] : storedCell
                x: (cell % root.columns) * desktopArea.cellW
                y: Math.floor(cell / root.columns) * desktopArea.cellH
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

                function placeInCell() {
                    x = Qt.binding(function() { return (cell % root.columns) * desktopArea.cellW })
                    y = Qt.binding(function() { return Math.floor(cell / root.columns) * desktopArea.cellH })
                }

                onShownChanged: Qt.callLater(root.updateCells)
                onStoredCellChanged: Qt.callLater(root.updateCells)
                Component.onCompleted: Qt.callLater(root.updateCells)
                Component.onDestruction: Qt.callLater(root.updateCells)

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
                            root.openFolder(desktopDelegate.folderId, desktopDelegate.folderName,
                                            desktopDelegate.folderColor, desktopDelegate.folderApps)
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
                                desktopDelegate.placeInCell()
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

                        root.storeShownCells()
                        root.storeCell(desktopDelegate, newGridY * root.columns + newGridX)
                        desktopDelegate.placeInCell()
                    }

                    onCanceled: {
                        if (dragging) {
                            dragging = false
                            desktopDelegate.z = 1
                            clearDropTargets()
                            desktopDelegate.placeInCell()
                            root.iconDragEnded()
                        }
                    }
                }
            }
        }
    }
}
