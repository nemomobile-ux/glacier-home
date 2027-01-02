import QtQuick
import QtQuick.Window
import Nemo
import Nemo.Controls

import org.nemomobile.lipstick 0.1

Item {
    id: switcherItemRoot

    property real dragOffsetY: 0
    readonly property bool draggingAway: swipeUp.active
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
        enabled: !swipeUp.active
        NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
    }
    Behavior on opacity {
        enabled: !swipeUp.active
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
        dragOffsetY = Math.min(dragOffsetY, -height * 0.35)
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

        function isOnCloseButton(mouse) {
            var p = closeButton.mapFromItem(dragArea, mouse.x, mouse.y)
            return closeButton.contains(p)
        }

        onPressed: function(mouse) {
            // The close button takes the whole tap, as on its half below the card
            if (switcherItemRoot.closing || isOnCloseButton(mouse)) {
                mouse.accepted = false
            }
        }

        // A drag up or a swipe sideways takes the finger from this area, so a click is a tap
        onClicked: {
            if (Lipstick.compositor && model.window !== undefined) {
                Lipstick.compositor.windowToFront(model.window)
            }
            switcherItemRoot.activated()
        }

        // Up and down move the card, left and right scroll the list of cards: the direction that passes the drag
        // threshold first takes the finger. The list stops while the card moves (AppSwitcher), so it keeps the finger.
        DragHandler {
            id: swipeUp
            property real velocityY: 0
            property real lastMoveTime: 0
            target: null
            xAxis.enabled: false
            enabled: !switcherItemRoot.closing

            onActiveTranslationChanged: {
                if (active) {
                    switcherItemRoot.dragOffsetY = Math.min(Theme.dp(40), activeTranslation.y)
                }
            }
            onCentroidChanged: {
                if (active) {
                    velocityY = centroid.velocity.y
                    lastMoveTime = Date.now()
                }
            }
            onActiveChanged: {
                if (active) {
                    velocityY = 0
                    return
                }
                // A fast flick up, or a drag past 15% of the card (activeTranslation is 0 again here). A finger that
                // stopped before it lifted does not flick.
                var offset = switcherItemRoot.dragOffsetY
                var flick = velocityY < -Theme.dp(400) && Date.now() - lastMoveTime < 100
                if (offset < -dragArea.height * 0.15 || (offset < 0 && flick)) {
                    switcherItemRoot.close()
                } else {
                    switcherItemRoot.dragOffsetY = 0
                }
            }
        }
    }
}
