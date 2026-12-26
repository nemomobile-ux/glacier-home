import QtQuick
import Nemo
import Nemo.Controls
import QtQuick.Effects

import Amber.Mpris 1.0

Rectangle {
    id: root
    width: parent ? parent.width : 0
    height: mediaColumn.height + Theme.itemSpacingLarge * 2
    radius: Theme.dp(28)
    color: Qt.rgba(1, 1, 1, 0.10)
    visible: mprisManager.currentService !== "" || mprisManager.identity !== ""
    clip: true
    layer.enabled: true
    layer.smooth: true

    property var desktopModel: null
    property double trackLength: {
        var md = mprisManager.metadata || {}
        var raw = md["mpris:length"]
        if (raw === undefined || raw === null || raw === 0) {
            if (mprisManager.metaData && mprisManager.metaData.duration !== undefined) {
                raw = mprisManager.metaData.duration
            }
        }
        if (raw === undefined || raw === null) return 0
        var val = Number(raw)
        if (val <= 0) return 0
        if (val > 100000000) return val / 1000 // microseconds -> milliseconds
        return val
    }
    property double trackPosition: 0

    function updatePosition() {
        var val = mprisManager.position ? Number(mprisManager.position) : 0
        if (val > 100000000) val = val / 1000
        trackPosition = val
    }

    onTrackLengthChanged: {
        var md = mprisManager.metaData
        console.log("MediaCard: trackLength=" + trackLength + " position=" + trackPosition + " metadataKeys=" + (mprisManager.metadata ? Object.keys(mprisManager.metadata) : []) + " artUrl=" + mprisManager.artUrl + " metaData.artUrl=" + (md ? md.artUrl : "none"))
        root.updateCover()
    }

    Connections {
        target: mprisManager
        ignoreUnknownSignals: true
        function onPositionChanged() {
            root.updatePosition()
        }
        function onPlaybackStatusChanged() {
            root.updatePosition()
            root.updateCover()
        }
        function onMetaDataChanged() {
            root.updateCover()
        }
        function onMetadataChanged() {
            root.updateCover()
        }
        function onCurrentServiceChanged() {
            root.updateCover()
        }
    }

    Component.onCompleted: {
        updatePosition()
        updateCover()
    }

    function formatTime(ms) {
        var total = Math.max(0, Math.floor(ms / 1000))
        var minutes = Math.floor(total / 60)
        var seconds = total % 60
        return (minutes < 10 ? "0" + minutes : "" + minutes) + ":" + (seconds < 10 ? "0" + seconds : "" + seconds)
    }

    MprisController {
        id: mprisManager
    }

    property string coverUrl: ""

    function updateCover() {
        var art = mprisManager.artUrl ? mprisManager.artUrl.toString() : ""
        var md = mprisManager.metadata || {}
        var mdArt = md["mpris:artUrl"] ? md["mpris:artUrl"].toString() : ""
        var typedArt = (mprisManager.metaData && mprisManager.metaData.artUrl) ? mprisManager.metaData.artUrl.toString() : ""
        coverUrl = art !== "" ? art : (mdArt !== "" ? mdArt : typedArt)
    }

    Item {
        anchors.fill: parent
        visible: coverBackground.status === Image.Ready

        Image {
            id: coverBackground
            anchors.fill: parent
            source: root.coverUrl
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            visible: false
            layer.enabled: true
        }

        Rectangle {
            id: coverMask
            anchors.fill: parent
            radius: root.radius
            visible: false
            layer.enabled: true
        }

        MultiEffect {
            anchors.fill: parent
            source: coverBackground
            maskEnabled: true
            maskSource: coverMask
            opacity: 0.35
        }

        Rectangle {
            anchors.fill: parent
            radius: root.radius
            color: Qt.rgba(0, 0, 0, 0.25)
        }
    }

    Column {
        id: mediaColumn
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

            Image {
                id: sourceIcon
                width: Theme.fontSizeSmall
                height: width
                source: {
                    var icon = ""
                    if (root.desktopModel) {
                        if (mprisManager.desktopEntry) icon = root.desktopModel.iconForDesktopEntry(mprisManager.desktopEntry)
                        if (icon === "" && mprisManager.identity) icon = root.desktopModel.iconForDesktopEntry(mprisManager.identity)
                        if (icon === "" && mprisManager.currentService) {
                            var svc = mprisManager.currentService
                            var match = svc.match(/org\.mpris\.MediaPlayer2\.([^.]+)/)
                            if (match && match[1]) icon = root.desktopModel.iconForDesktopEntry(match[1])
                        }
                    }
                    if (icon.indexOf("/") === 0) return "file://" + icon
                    if (icon !== "") return "image://theme/" + icon
                    if (mprisManager.desktopEntry) return "image://theme/" + mprisManager.desktopEntry
                    return ""
                }
                fillMode: Image.PreserveAspectFit
                asynchronous: true
                visible: status === Image.Ready
                anchors.verticalCenter: parent.verticalCenter
            }

            Image {
                id: artIcon
                width: Theme.fontSizeSmall
                height: width
                source: !sourceIcon.visible && mprisManager.artUrl ? mprisManager.artUrl : ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                visible: !sourceIcon.visible && status === Image.Ready
                anchors.verticalCenter: parent.verticalCenter
            }

            NemoIcon {
                width: Theme.fontSizeSmall
                height: width
                source: "image://theme/apps"
                color: Theme.textColor
                opacity: 0.8
                visible: !sourceIcon.visible && !artIcon.visible
                anchors.verticalCenter: parent.verticalCenter
            }

            Label {
                width: parent.width - Theme.fontSizeSmall - Theme.itemSpacingSmall
                text: mprisManager.identity || qsTr("Media player")
                color: Theme.textColor
                opacity: 0.75
                font.pixelSize: Theme.fontSizeSmall
                elide: Text.ElideRight
                anchors.verticalCenter: parent.verticalCenter
            }
        }

        Label {
            width: parent.width
            text: {
                if (!mprisManager.currentService && mprisManager.identity === "") return ""
                var md = mprisManager.metadata || {}
                var title = md["xesam:title"] ? md["xesam:title"].toString() : ""
                var artist = ""
                if (md["xesam:artist"]) {
                    artist = Array.isArray(md["xesam:artist"]) ? md["xesam:artist"].join(", ") : md["xesam:artist"].toString()
                }
                if (title === "" && mprisManager.metaData && mprisManager.metaData.title) {
                    title = mprisManager.metaData.title.toString()
                }
                if (artist === "" && mprisManager.metaData && mprisManager.metaData.contributingArtist) {
                    var ca = mprisManager.metaData.contributingArtist
                    artist = Array.isArray(ca) ? ca.join(", ") : ca.toString()
                }
                console.log("MediaCard: title=" + title + " artist=" + artist)
                if (title !== "" && artist !== "") return title + " - " + artist
                return title !== "" ? title : artist
            }
            color: Theme.textColor
            font.pixelSize: Theme.fontSizeLarge
            font.bold: true
            elide: Text.ElideRight
            horizontalAlignment: Text.AlignHCenter
        }

        Column {
            width: parent.width
            spacing: Theme.itemSpacingExtraSmall
            visible: root.trackLength > 0

            Rectangle {
                width: parent.width
                height: Theme.dp(4)
                radius: height / 2
                color: Qt.rgba(1, 1, 1, 0.2)

                Rectangle {
                    width: root.trackLength > 0 ? Math.min(parent.width, parent.width * root.trackPosition / root.trackLength) : 0
                    height: parent.height
                    radius: height / 2
                    color: Theme.textColor
                }
            }

            Item {
                width: parent.width
                height: timeLeft.height

                Label {
                    id: timeLeft
                    anchors.left: parent.left
                    text: root.formatTime(root.trackPosition)
                    color: Theme.textColor
                    opacity: 0.75
                    font.pixelSize: Theme.fontSizeExtraSmall || 0
                }

                Label {
                    anchors.right: parent.right
                    text: root.formatTime(root.trackLength)
                    color: Theme.textColor
                    opacity: 0.75
                    font.pixelSize: Theme.fontSizeExtraSmall || 0
                }
            }
        }

        Item {
            width: parent.width
            height: Theme.itemHeightMedium

            NemoIcon {
                id: mediaPrev
                width: Theme.itemHeightSmall
                height: width
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left
                anchors.leftMargin: Theme.itemSpacingLarge
                source: "image://theme/backward"
                color: Theme.textColor
                opacity: mprisManager.canGoPrevious ? 1.0 : 0.4
                MouseArea {
                    anchors.fill: parent
                    onClicked: if (mprisManager.canGoPrevious) mprisManager.previous()
                }
            }

            NemoIcon {
                id: mediaPlay
                width: Theme.itemHeightSmall
                height: width
                anchors.centerIn: parent
                source: mprisManager.playbackStatus === Mpris.Playing ? "image://theme/pause" : "image://theme/play"
                color: Theme.textColor
                MouseArea {
                    anchors.fill: parent
                    onClicked: (mprisManager.playbackStatus === Mpris.Playing) ? mprisManager.pause() : mprisManager.play()
                }
            }

            NemoIcon {
                id: mediaNext
                width: Theme.itemHeightSmall
                height: width
                anchors.verticalCenter: parent.verticalCenter
                anchors.right: parent.right
                anchors.rightMargin: Theme.itemSpacingLarge
                source: "image://theme/forward"
                color: Theme.textColor
                opacity: mprisManager.canGoNext ? 1.0 : 0.4
                MouseArea {
                    anchors.fill: parent
                    onClicked: if (mprisManager.canGoNext) mprisManager.next()
                }
            }
        }
    }
}
