import QtQuick
import QtQuick.Window
import Nemo
import Nemo.Controls

import org.nemomobile.lipstick 0.1

Item {
    id: switcherItemRoot

    property real dragOffsetY: 0
    property bool draggingAway: false
    property bool closing: false
    property var launcherModel: null

    signal activated()
    signal dismissed()

    readonly property var window: Lipstick.compositor ? Lipstick.compositor.windowForId(model.window) : null
    function resolveIconSource(iconId) {
        if (!iconId || iconId.length === 0) {
            return ""
        }
        if (iconId.indexOf("/") === 0) {
            return "file://" + iconId
        }
        if (iconId.indexOf("://") !== -1) {
            return iconId
        }
        return "image://theme/" + iconId
    }

    property string appIcon: {
        try {
            if (window) {
                var winIcon = window.icon || window.appIcon || ""
                var resolved = resolveIconSource(String(winIcon))
                if (resolved.length > 0) {
                    return resolved
                }
            }

            if (launcherModel && window) {
                var appId = String(window.appId || "")
                var title = String(window.title || "")
                // All apps, also the ones in launcher folders
                var apps = launcherModel.allItems
                for (var i = 0; i < apps.itemCount; i++) {
                    var entry = apps.get(i)
                    if (!entry) {
                        continue
                    }
                    var entryFile = String(entry.filePath || entry.filename || entry.desktopFile || "")
                    var entryName = entryFile.split("/").pop().replace(/\.desktop$/, "")
                    var entryExec = String(entry.exec || "")
                    var match = false
                    if (appId.length > 0 && entryName === appId) {
                        match = true
                    }
                    if (!match && appId.length > 0 && entryExec.indexOf(appId) !== -1) {
                        match = true
                    }
                    if (!match && title.length > 0 && String(entry.title || entry.name || "") === title) {
                        match = true
                    }
                    if (match) {
                        var iconId = String(entry.iconId || entry.icon || "")
                        var iconResolved = resolveIconSource(iconId)
                        if (iconResolved.length > 0) {
                            return iconResolved
                        }
                    }
                }
            }

            var modelIcon = resolveIconSource(String(model.icon || ""))
            if (modelIcon.length > 0) {
                return modelIcon
            }
        } catch (e) {
        }
        return "image://theme/application-x-executable"
    }

    width: parent ? parent.width : 0
    height: parent ? parent.height : 0

    Item {
        id: previewCard
        anchors.fill: parent
        clip: true

        WindowPixmapItem {
            id: windowPixmap
            property int angle: switcherItemRoot.window ? Screen.angleBetween(switcherItemRoot.window.contentOrientation, Screen.primaryOrientation) : 0
            // An app that rotates itself (Nemo Controls) draws turned content into a buffer of the panel's shape:
            // keep the shape of the buffer, turn it back, and fit the turned thumbnail into the card
            property bool turned: Math.abs(angle) % 180 !== 0
            property real srcW: switcherItemRoot.window ? switcherItemRoot.window.width : parent.width
            property real srcH: switcherItemRoot.window ? switcherItemRoot.window.height : parent.height
            // The icon and the close button stick out by half their height above and below the card
            property real buttonSize: Theme.iconSizeLauncher * 2
            property real fitScale: turned
                                    ? Math.min(parent.width / Math.max(1, srcH),
                                               parent.height / Math.max(1, srcW + buttonSize))
                                    : Math.min(parent.width / Math.max(1, srcW),
                                               parent.height / Math.max(1, srcH + buttonSize))
            // Size of the card on the screen, after the rotation and the scale
            property real shownWidth: (Math.abs(angle) % 180 === 0 ? width : height) * scale
            property real shownHeight: (Math.abs(angle) % 180 === 0 ? height : width) * scale
            anchors.centerIn: parent
            width: srcW
            height: srcH
            rotation: -angle
            scale: fitScale
            windowId: model.window
            smooth: true
            radius: Theme.dp(28)
        }

        // The card as it is shown, after the turn and the scale: the icon and the close button stay on its top and
        // bottom edges also when the thumbnail is turned
        Item {
            id: shownCard
            anchors.centerIn: parent
            width: windowPixmap.shownWidth
            height: windowPixmap.shownHeight

            Image {
                id: iconImage
                anchors.verticalCenter: parent.top
                anchors.horizontalCenter: parent.horizontalCenter
                width: Theme.iconSizeLauncher * 2 * windowPixmap.scale
                height: width
                source: switcherItemRoot.appIcon
                fillMode: Image.PreserveAspectFit
                smooth: true
                asynchronous: true
                visible: status === Image.Ready
                z: 2
            }

            CloseButton {
                id: closeButton
                anchors.verticalCenter: parent.bottom
                anchors.horizontalCenter: parent.horizontalCenter
                width: Theme.iconSizeLauncher * 2 * windowPixmap.scale
                height: width
                z: 5
                onClicked: switcherItemRoot.close()
            }
        }
    }

    transform: Translate { y: switcherItemRoot.dragOffsetY }

    opacity: closing ? 0 : (1 - Math.min(0.45, Math.abs(dragOffsetY) / Math.max(1, height)))
    scale: closing ? 0.96 : 1

    Behavior on dragOffsetY {
        enabled: !dragArea.pressed && !switcherItemRoot.closing
        NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
    }
    Behavior on opacity {
        enabled: !dragArea.pressed
        NumberAnimation { duration: 150 }
    }
    Behavior on scale {
        NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
    }

    function close() {
        if (closing) {
            return
        }
        closing = true
        dragOffsetY = -height * 0.35
        closeTimer.restart()
    }

    Timer {
        id: closeTimer
        interval: 160
        repeat: false
        onTriggered: {
            if (Lipstick.compositor && model.window !== undefined) {
                Lipstick.compositor.closeClientForWindowId(model.window)
            }
            switcherItemRoot.dismissed()
        }
    }

    MouseArea {
        id: dragArea
        // Only the card: a landscape window leaves empty bands above and below it in its slot
        anchors.centerIn: parent
        width: windowPixmap.shownWidth
        height: windowPixmap.shownHeight
        z: 1
        property real pressY: 0
        property real pressX: 0
        property bool moved: false
        property bool horizontal: false

        function isOnCloseButton(mouse) {
            var p = closeButton.mapFromItem(dragArea, mouse.x, mouse.y)
            return closeButton.contains(p)
        }

        onPressed: function(mouse) {
            if (switcherItemRoot.closing) {
                return
            }
            // The close button takes the whole tap, as on its half below the card: a finger that moves a little while
            // it taps is still a click there, here it would start a drag
            if (isOnCloseButton(mouse)) {
                mouse.accepted = false
                return
            }
            pressY = mouse.y
            pressX = mouse.x
            moved = false
            horizontal = false
            switcherItemRoot.draggingAway = false
        }

        onPositionChanged: function(mouse) {
            if (switcherItemRoot.closing || horizontal) {
                return
            }
            var dy = mouse.y - pressY
            var dx = mouse.x - pressX
            if (!moved) {
                if (Math.abs(dx) > Theme.dp(8) && Math.abs(dx) > Math.abs(dy)) {
                    horizontal = true
                    switcherItemRoot.dragOffsetY = 0
                    return
                }
                if (Math.abs(dy) > Theme.dp(8) && Math.abs(dy) > Math.abs(dx)) {
                    moved = true
                    switcherItemRoot.draggingAway = true
                }
            }
            if (moved) {
                switcherItemRoot.dragOffsetY = Math.min(Theme.dp(40), dy)
                if (dy < 0) {
                    switcherItemRoot.dragOffsetY = dy
                }
            }
        }

        onReleased: function(mouse) {
            if (switcherItemRoot.closing) {
                return
            }
            var dy = mouse.y - pressY
            if (moved && !horizontal && dy < -height * 0.22) {
                switcherItemRoot.close()
                return
            }
            switcherItemRoot.dragOffsetY = 0
            switcherItemRoot.draggingAway = false
        }

        onCanceled: {
            if (!switcherItemRoot.closing) {
                switcherItemRoot.dragOffsetY = 0
                switcherItemRoot.draggingAway = false
            }
        }

        onClicked: function(mouse) {
            if (switcherItemRoot.closing || moved || horizontal) {
                return
            }
            if (Lipstick.compositor && model.window !== undefined) {
                Lipstick.compositor.windowToFront(model.window)
            }
            switcherItemRoot.activated()
        }
    }
}
