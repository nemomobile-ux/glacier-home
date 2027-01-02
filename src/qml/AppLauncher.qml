/* This file is part of glacier-home, a nice user experience for touchscreens.
//
// Permission is hereby granted, free of charge, to any person obtaining a copy
// of this software and associated documentation files (the "Software"), to deal
// in the Software without restriction, including without limitation the rights
// to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
// copies of the Software, and to permit persons to whom the Software is
// furnished to do so, subject to the following conditions:
//
// The above copyright notice and this permission notice shall be included in
// all copies or substantial portions of the Software.
//
// THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
// IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
// AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
// LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
// OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
// SOFTWARE.
//
// Copyright (c) 2011, Tom Swindell <t.swindell@rubyx.co.uk>
// Copyright (c) 2012, Timur Kristóf <venemo@fedoraproject.org>
// Copyright (c) 2017, Eetu Kahelin
// Copyright (c) 2018-2025, Chupligin Sergey <neochapay@gmail.com>
*/

import QtQuick

import org.nemomobile.lipstick
import Nemo.Configuration
import Nemo.Notifications
import Nemo
import Nemo.Controls

import "applauncher"
import "mainscreen"

// App Launcher page
// the place for browsing installed applications and launching them

Flickable{
    id: appLauncher
    property var switcher: null
    property alias searchString: searchListView.searchString
    property alias launcherFolderModel: launcherModel
    property var contextMenuItem: null
    property string uninstallingDesktopFile: ""
    property var dockApps: []
    signal closeDrawer()
    signal addToDock(string desktopFile)
    signal removeFromDock(string desktopFile)

    onVisibleChanged: {
        if (!visible) {
            searchListView.cleanup()
        }
    }
    // Moved between the drawer and the page of the infinite pager: the grid would keep the scroll of the other place
    onParentChanged: gridview.positionViewAtBeginning()
    signal addToHomeScreen(string desktopFile)
    signal removeFromHomeScreen(string desktopFile)

    // The scaling of glacier-settings (Display). The fonts follow it in Theme, the icons and the cells here.
    property real sizeFactor: Theme.dpScaleFactor
    // With the factor 1 a cell is a quarter of the shorter screen side: 4 icons in a row in portrait.
    // Whole pixels, so that the row of 4 at the factor 1 is not lost to a rounding error.
    readonly property int cellSize: Math.max(1, Math.floor(Math.min(width, height) / 4 * sizeFactor))
    readonly property real iconSize: cellSize * 0.58
    // Two lines of an app name under its icon; Text rounds each line up to whole pixels
    readonly property real captionHeight: Math.ceil(captionMetrics.lineSpacing) * 2

    FontMetrics {
        id: captionMetrics
        font.pixelSize: Theme.fontSizeLarge
    }

    interactive: false
    boundsBehavior: Flickable.StopAtBounds

    // A vertical swipe over the open drawer closes it (MainScreen.qml), but only when it cannot scroll the apps:
    // a swipe down when the grid was at its top at the start of the swipe, a swipe up when it was at its end.
    property bool swipeStartedAtTop: true
    property bool swipeStartedAtEnd: true

    function swipeStarted() {
        swipeStartedAtTop = gridview.atYBeginning
        swipeStartedAtEnd = gridview.atYEnd
    }

    function swipeClosesDrawer(down) {
        return down ? swipeStartedAtTop : swipeStartedAtEnd
    }

    ConfigurationValue {
        id: alwaysShowSearch
        key: "/home/glacier/appLauncher/alwaysShowSearch"
        defaultValue: true

        onValueChanged: {
            searchListView.visible =  alwaysShowSearch.value
        }
    }

    // Used when the search panel is not always shown: false means never, true means on pull down
    ConfigurationValue {
        id: showSearchOnPull
        key: "/home/glacier/appLauncher/showSearchOnPull"
        defaultValue: true
    }

    LauncherFolderModel{
        id: launcherModel

        Component.onCompleted: {
            blacklistedApplications = fileUtils.getBlacklistedApplications();
        }
    }

    Connections {
        target: pkgUtils
        function onPackageManagerTransactionStarted() {
            uninstallNotification.summary = qsTr("Uninstalling application")
            uninstallNotification.body = ""
            uninstallNotification.progress = -1
            uninstallNotification.publish()
        }

        function onPackageManagerActionProgress(action, status, progress) {
            if (action) {
                uninstallNotification.summary = action
            }
            if (status) {
                uninstallNotification.body = status
            }
            uninstallNotification.progress = progress
            uninstallNotification.publish()
        }

        function onPackageManagerTransactionFinished() {
            uninstallNotification.progress = 0
            uninstallNotification.close()
            appLauncher.uninstallingDesktopFile = ""
        }
    }

    Notification{
        id: uninstallNotification
        appName: qsTr("Package manager")
        itemCount: 1
    }

    // One watcher per app, so launches from folders and the search list are followed too
    Instantiator {
        model: launcherModel.allItems
        delegate: LaunchWatcher {
            app: model.object
            compositor: Lipstick.compositor
            windowModel: switcher ? switcher.switchModel : null
            onLaunchFailed: {
                launchFailedNotification.summary = qsTr("%1 did not show a window").arg(app.title)
                launchFailedNotification.previewSummary = launchFailedNotification.summary
                launchFailedNotification.publish()
            }
        }
    }

    Notification {
        id: launchFailedNotification
        isTransient: true
    }

    /*top search line*/
    SearchListView {
        id: searchListView
        width: appLauncher.width
        visible: alwaysShowSearch.value
        z: 2

        anchors{
            bottom: parent.bottom
            bottomMargin: Theme.itemSpacingHuge + Theme.itemSpacingLarge
        }

        Timer{
            id: searchListViewTimer;
            running: false;
            interval: 7000;
            repeat: true
            onTriggered: {
                if(searchString.length < 1 && alwaysShowSearch.value == false)
                {
                    searchListView.cleanup()
                }
            }
        }
    }

    Connections {
        target: lockScreen
        function onVisibleChanged() {
            if(LipstickSettings.lockscreenVisible) {
                searchListView.cleanup()
                appLauncher.contextMenuItem = null
                appPermissionsPage.launcherItem = null
            }
        }
    }

    Connections {
        target: Lipstick.compositor
        function onDisplayOff() {
            searchListView.cleanup()
            appLauncher.contextMenuItem = null
            appPermissionsPage.launcherItem = null
        }
        function onWindowAdded(window) {
            if(window.category === ""
               && window.title !== "Home"
               && !Lipstick.compositor.isInputMethodWindow(window))
            {
                searchListView.cleanup()
                appLauncher.contextMenuItem = null
            }
        }
        function onWindowRaised(window) {
            if(window.category === ""
                    && window.title !== "Home"
                    && !Lipstick.compositor.isInputMethodWindow(window)){
                searchListView.cleanup()
                appLauncher.contextMenuItem = null
            }
        }
    }

    onSearchStringChanged: searchListViewTimer.restart()

    /*app grid*/

    Item {
        id: appLauncherGridContainer
        width: parent.width
        // Ends above the search field, which keeps a margin to the bottom: it covered the labels of the last row
        height: parent.height - (searchListView.visible
                                 ? searchListView.height + searchListView.anchors.bottomMargin : 0)
        visible: !searchListView.searchActive

        anchors.top: parent.top

        GridView {
            id: gridview
            property real referenceWidth: Math.min(appLauncher.width, appLauncher.height)
            // As many cells as fit across the screen; the grid is a bit narrower than the screen
            property int gridColumns: Math.max(1, Math.floor(Math.max(width, referenceWidth) / appLauncher.cellSize))
            cellWidth:  width / gridColumns
            cellHeight: appLauncher.iconSize + Theme.itemSpacingMedium + appLauncher.captionHeight
            boundsBehavior: Flickable.StopAtBounds

            height: parent.height - statusbar.height - Theme.itemSpacingLarge
            width: parent.width - Theme.itemSpacingLarge
            anchors.top: parent.top
            anchors.topMargin: statusbar.height + Theme.itemSpacingLarge
            anchors.horizontalCenter: parent.horizontalCenter

            cacheBuffer: (gridview.contentHeight > 0) ? gridview.contentHeight : 0

            property Item reorderItem
            property bool onUninstall
            property var switcher: null
            property int iconSize: Theme.itemHeightSmall

            maximumFlickVelocity: parent.height * 4

            visible: searchString.length === 0

            property int minCellSize: Theme.iconSizeLauncher +  Theme.iconSizeLauncher/2
            property int rows: Math.floor(parent.height / cellWidth)
            property int columns:  Math.floor(parent.width / cellHeight)

            y: 0

            Behavior on y {
                NumberAnimation { duration: 200 }
            }

            onContentYChanged: {
                if( contentY < -Theme.itemHeightHuge && !alwaysShowSearch.value && showSearchOnPull.value ) {
                    searchListView.visible = true
                    searchListView.anchors.bottomMargin = Theme.itemSpacingLarge
                    searchListView.searchField.forceActiveFocus()
                    searchListViewTimer.running = true
                }
            }

            property int folderIndex: -1
            // An app dropped on another app makes a folder, dropped on a folder goes into it
            property bool isRootFolder: true
            property bool newFolderActive: false
            property bool newFolder: newFolderActive && isRootFolder && folderIndex >= 0
            clip: true

            footer: Item {
                height: Math.min(desktop.width,desktop.height)/10
            }

            onFolderIndexChanged: if (folderIndex == -1) newFolderActive = false

            model: launcherModel

            //Using loader that in the future we can also have widgets as delegate
            delegate: Loader {
                id:loader
                width: gridview.cellWidth
                height: gridview.cellHeight
                onXChanged: item.x = x
                onYChanged: item.y = y
                property QtObject modelData : model
                property int cellIndex: index
                sourceComponent: object.type == LauncherModel.Folder ? folder : app
            }

            Component {
                id:app
                LauncherItemDelegate {
                    id: launcherItem
                    parent: gridview
                    parentItem: gridview
                    iconCaption.color:Theme.textColor
                    folderModel:launcherModel

                    Component.onCompleted: {
                        if(modelData) {
                            launcherItem.iconCaption.text = modelData.object.title
                            launcherItem.isFolder = modelData.object.type == LauncherModel.Folder
                            launcherItem.source = modelData.object.iconId == "" ? "/usr/share/glacier-home/qml/theme/default-icon.png" : (modelData.object.iconId.indexOf("/") == 0 ? "file://" : "image://theme/") + modelData.object.iconId
                        }
                    }

                    onContextMenuRequested: {
                        appLauncher.contextMenuItem = modelData ? modelData.object : null
                    }
                }
            }
            Component {
                id:folder
                LauncherItemFolder {
                    id: launcherfolder
                    parent: gridview
                    iconCaption.color:Theme.textColor
                    iconCaption.text: modelData.object.title
                    isFolder: modelData.object.type == LauncherModel.Folder
                    folderAppsCount: isFolder && modelData.object ? modelData.object.itemCount : 0
                    folderModel:launcherModel
                }
            }
        }
    }

    // The folders of the launcher and of the home screen
    DesktopFolderView {
        id: folderLoader
        onContextMenuRequested: function(appObject) {
            appLauncher.contextMenuItem = appObject
        }
    }

    // The model is 0 after a folder closed
    readonly property bool folderOpen: folderLoader.model ? true : false

    // The home screen folders of the new UI open here too (HomeDesktop.qml)
    function openFolder(folder) {
        folderLoader.model = folder
    }

    function closeFolder() {
        folderLoader.closeFolder()
    }

    //When display goes off, close the folderloader
    Connections {
        target: Lipstick.compositor
        function onDisplayOff() {
            folderLoader.model = 0
        }
    }

    // Over the whole screen, as the folder view: in the new UI a home screen folder shows while the drawer is hidden
    Item {
        id: contextMenuOverlay
        parent: desktop
        visible: appLauncher.contextMenuItem !== null
        width: desktop.width
        height: desktop.height
        z: 10000000000

        MouseArea {
            anchors.fill: parent
            onClicked: appLauncher.contextMenuItem = null
        }

        Rectangle {
            id: contextMenuPanel
            width: Math.min(parent.width * 0.6, Theme.itemWidthExtraLarge)
            height: contextMenuColumn.height + Theme.itemSpacingMedium * 2
            radius: Theme.itemSpacingSmall
            color: Theme.backgroundColor
            border.color: Theme.textColor
            border.width: 1
            anchors.centerIn: parent

            MouseArea {
                anchors.fill: parent
            }

            Column {
                id: contextMenuColumn
                width: parent.width - Theme.itemSpacingMedium * 2
                anchors.centerIn: parent
                spacing: Theme.itemSpacingSmall

                Label {
                    width: parent.width
                    text: appLauncher.contextMenuItem ? appLauncher.contextMenuItem.title : ""
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.textColor
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight
                }

                Button {
                    width: parent.width
                    height: Theme.itemHeightSmall
                    text: qsTr("Add to home screen")
                    onClicked: {
                        if (appLauncher.contextMenuItem) {
                            var filePath = String(appLauncher.contextMenuItem.filePath || "")
                            appLauncher.addToHomeScreen(filePath)
                        }
                        appLauncher.contextMenuItem = null
                    }
                }

                // Only apps that sailjail starts in a sandbox have permissions, or that the user took out of it
                Button {
                    width: parent.width
                    height: Theme.itemHeightSmall
                    visible: appLauncher.contextMenuItem !== null
                             && (appLauncher.contextMenuItem.isSandboxed === true
                                 || appLauncher.contextMenuItem.sandboxingDisabled === true)
                    text: qsTr("App permissions")
                    onClicked: {
                        appPermissionsPage.launcherItem = appLauncher.contextMenuItem
                        appLauncher.contextMenuItem = null
                    }
                }

                Button {
                    width: parent.width
                    height: Theme.itemHeightSmall
                    text: qsTr("Uninstall")
                    onClicked: {
                        if (appLauncher.contextMenuItem) {
                            var filePath = appLauncher.contextMenuItem.filePath
                            var title = appLauncher.contextMenuItem.title || ""
                            if (filePath) {
                                appLauncher.uninstallingDesktopFile = filePath
                                if (!pkgUtils.uninstallApplication(filePath)) {
                                    appLauncher.uninstallingDesktopFile = ""
                                    uninstallNotification.summary = qsTr("Package not found")
                                    uninstallNotification.body = filePath || title
                                    uninstallNotification.progress = 0
                                    uninstallNotification.publish()
                                }
                            } else {
                                uninstallNotification.summary = qsTr("Package not found")
                                uninstallNotification.body = title
                                uninstallNotification.progress = 0
                                uninstallNotification.publish()
                            }
                        }
                        appLauncher.contextMenuItem = null
                    }
                }

                Button {
                    width: parent.width
                    height: Theme.itemHeightSmall
                    text: qsTr("Cancel")
                    onClicked: appLauncher.contextMenuItem = null
                }
            }
        }
    }

    // The sailjail permissions of an app, from the menu above; created only while shown
    Loader {
        id: appPermissionsPage
        property var launcherItem: null
        parent: desktop
        width: desktop.width
        height: desktop.height
        z: 10000000000
        source: launcherItem !== null ? Qt.resolvedUrl("applauncher/AppPermissionsPage.qml") : ""
        onLoaded: item.launcherItem = Qt.binding(() => appPermissionsPage.launcherItem)

        Connections {
            target: appPermissionsPage.item
            function onClosed() {
                appPermissionsPage.launcherItem = null
            }
        }
    }
}
