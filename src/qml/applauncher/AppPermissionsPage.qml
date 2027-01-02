// SPDX-License-Identifier: BSD-3-Clause
import QtQuick
import Nemo
import Nemo.Controls
import org.nemomobile.glacier

// The sailjail permissions of an app, from the long press menu of the launcher: what the app requests, what is
// granted, whether it may start, and "Ask again" for the permission prompt on its next start
Rectangle {
    id: page

    // The LauncherItem of the app
    property var launcherItem: null
    readonly property alias permissions: appPermissions

    signal closed()

    color: Theme.backgroundColor

    // The x-sailjail-description lines of /etc/sailjail/permissions/*.permission (sailjail-permissions)
    readonly property var titles: ({
        "Accounts": qsTr("Accounts"),
        "Ambience": qsTr("Ambience"),
        "AppLaunch": qsTr("User services"),
        "ApplicationInstallation": qsTr("Install apps"),
        "Audio": qsTr("Play and record audio"),
        "Bluetooth": qsTr("Bluetooth"),
        "Calendar": qsTr("Calendar"),
        "CallRecordings": qsTr("Call recordings"),
        "Camera": qsTr("Camera"),
        "CaptivePortal": qsTr("Captive portal login"),
        "CommunicationHistory": qsTr("Communication history"),
        "Compatibility": qsTr("Compatibility"),
        "Connman": qsTr("Change network setup"),
        "Contacts": qsTr("Contacts"),
        "Documents": qsTr("Documents"),
        "Downloads": qsTr("Downloads"),
        "Email": qsTr("Email"),
        "FingerprintSensor": qsTr("Fingerprint sensor"),
        "GnuPG": qsTr("GnuPG"),
        "Internet": qsTr("Internet"),
        "Location": qsTr("Positioning"),
        "MediaIndexing": qsTr("Media index"),
        "Messages": qsTr("Messages"),
        "Microphone": qsTr("Access microphone"),
        "Music": qsTr("Music"),
        "NFC": qsTr("NFC"),
        "Notifications": qsTr("Notifications"),
        "Phone": qsTr("Phone"),
        "Pictures": qsTr("Pictures"),
        "PublicDir": qsTr("Public directory"),
        "RemovableMedia": qsTr("Removable media"),
        "Secrets": qsTr("Secrets"),
        "Sensors": qsTr("Sensors"),
        "Sharing": qsTr("Sharing"),
        "Synchronization": qsTr("Synchronization"),
        "Thumbnails": qsTr("Thumbnails"),
        "UDisks": qsTr("Manage and access storage devices"),
        "UDisksListen": qsTr("Access storage device information"),
        "UserDirs": qsTr("User directories"),
        "Videos": qsTr("Videos"),
        "WebView": qsTr("Web content")
    })

    // An app without an [X-Sailjail] section runs in the default profile; the user may start it without it
    readonly property bool sandboxChoice: appPermissions.mode === "Compatibility"
    readonly property bool sandboxOff: sandboxChoice && page.launcherItem.sandboxingDisabled === true

    function permissionTitle(permission) {
        return titles[permission] || permission
    }

    SailjailAppPermissions {
        id: appPermissions
        // lipstick and sailjaild name an app by its desktop file without ".desktop"
        application: page.launcherItem
                     ? String(page.launcherItem.filePath).replace(/^.*\//, "").replace(/\.desktop$/, "")
                     : ""
    }

    // Taps do not reach the launcher below
    MouseArea {
        anchors.fill: parent
    }

    Flickable {
        id: flickable
        anchors.fill: parent
        anchors.topMargin: statusbar.height
        contentHeight: column.height + Theme.itemSpacingLarge
        boundsBehavior: Flickable.StopAtBounds
        clip: true

        Column {
            id: column
            width: flickable.width

            Row {
                x: Theme.itemSpacingLarge
                width: parent.width - Theme.itemSpacingLarge * 2
                height: Theme.itemHeightExtraLarge + Theme.itemSpacingLarge * 2
                spacing: Theme.itemSpacingLarge

                Image {
                    id: appIcon
                    width: Theme.itemHeightExtraLarge
                    height: width
                    anchors.verticalCenter: parent.verticalCenter
                    sourceSize.width: width
                    sourceSize.height: height
                    source: {
                        const icon = page.launcherItem ? page.launcherItem.iconId : ""
                        if (icon === "") {
                            return "/usr/share/glacier-home/qml/theme/default-icon.png"
                        }
                        return (icon.charAt(0) === "/" ? "file://" : "image://theme/") + icon
                    }
                }

                Column {
                    width: parent.width - appIcon.width - parent.spacing
                    anchors.verticalCenter: parent.verticalCenter

                    Label {
                        width: parent.width
                        text: page.launcherItem ? page.launcherItem.title : ""
                        font.pixelSize: Theme.fontSizeLarge
                        elide: Text.ElideRight
                    }

                    Label {
                        width: parent.width
                        text: qsTr("App permissions")
                        font.pixelSize: Theme.fontSizeSmall
                        opacity: 0.7
                        elide: Text.ElideRight
                    }
                }
            }

            CheckDelegate {
                width: parent.width
                visible: page.sandboxChoice
                text: qsTr("Sandbox")
                checked: !page.sandboxOff
                onClicked: {
                    page.launcherItem.sandboxingDisabled = !checked
                    checked = Qt.binding(() => !page.sandboxOff)
                }
            }

            Label {
                x: Theme.itemHeightLarge / 2
                width: parent.width - x - Theme.itemSpacingLarge
                visible: page.sandboxChoice
                text: page.sandboxOff
                      ? qsTr("The app starts without a sandbox. It can read and change all your files and settings.")
                      : qsTr("No sandbox profile of its own: it may not find its own settings and files.")
                font.pixelSize: Theme.fontSizeSmall
                opacity: 0.7
                wrapMode: Text.Wrap
                bottomPadding: Theme.itemSpacingMedium
            }

            CheckDelegate {
                id: launchAllowedSwitch
                width: parent.width
                visible: !page.sandboxOff
                text: qsTr("Allowed to start")
                checked: appPermissions.launchAllowed === SailjailAppPermissions.LaunchAlways
                onClicked: {
                    appPermissions.setLaunchAllowed(checked ? SailjailAppPermissions.LaunchAlways
                                                            : SailjailAppPermissions.LaunchNever)
                    // Shows what sailjaild keeps, also when it refuses the change
                    checked = Qt.binding(() => appPermissions.launchAllowed === SailjailAppPermissions.LaunchAlways)
                }
            }

            Label {
                x: Theme.itemHeightLarge / 2
                width: parent.width - x - Theme.itemSpacingLarge
                visible: !page.sandboxOff && appPermissions.launchAllowed === SailjailAppPermissions.LaunchUnset
                text: qsTr("Not decided yet: the app asks on its next start")
                font.pixelSize: Theme.fontSizeSmall
                opacity: 0.7
                wrapMode: Text.Wrap
            }

            Label {
                x: Theme.itemSpacingLarge
                width: parent.width - Theme.itemSpacingLarge * 2
                topPadding: Theme.itemSpacingLarge
                bottomPadding: Theme.itemSpacingSmall
                visible: !page.sandboxOff
                text: qsTr("Permissions")
                color: Theme.accentColor
                font.pixelSize: Theme.fontSizeSmall
            }

            Repeater {
                model: appPermissions.requested
                delegate: CheckDelegate {
                    width: column.width
                    visible: !page.sandboxOff
                    text: page.permissionTitle(modelData)
                    enabled: appPermissions.launchAllowed === SailjailAppPermissions.LaunchAlways
                    checked: appPermissions.granted.indexOf(modelData) >= 0
                    onClicked: {
                        appPermissions.setGranted(modelData, checked)
                        checked = Qt.binding(() => appPermissions.granted.indexOf(modelData) >= 0)
                    }
                }
            }

            Label {
                x: Theme.itemHeightLarge / 2
                width: parent.width - x - Theme.itemSpacingLarge
                visible: !page.sandboxOff && appPermissions.requested.length === 0
                text: qsTr("The app asks for no permissions")
                font.pixelSize: Theme.fontSizeSmall
                opacity: 0.7
                wrapMode: Text.Wrap
            }

            Label {
                x: Theme.itemSpacingLarge
                width: parent.width - Theme.itemSpacingLarge * 2
                topPadding: Theme.itemSpacingLarge
                visible: text !== ""
                text: appPermissions.errorText
                wrapMode: Text.Wrap
            }

            Item {
                width: parent.width
                height: Theme.itemSpacingLarge
            }

            Button {
                x: Theme.itemSpacingLarge
                width: parent.width - Theme.itemSpacingLarge * 2
                height: Theme.itemHeightMedium
                text: qsTr("Ask again")
                enabled: page.sandboxOff || appPermissions.launchAllowed !== SailjailAppPermissions.LaunchUnset
                onClicked: {
                    page.launcherItem.sandboxingDisabled = false
                    appPermissions.askAgain()
                }
            }

            Item {
                width: parent.width
                height: Theme.itemSpacingMedium
            }

            Button {
                x: Theme.itemSpacingLarge
                width: parent.width - Theme.itemSpacingLarge * 2
                height: Theme.itemHeightMedium
                text: qsTr("Close")
                onClicked: page.closed()
            }
        }
    }
}
