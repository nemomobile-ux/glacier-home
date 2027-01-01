/*
 * Copyright (C) 2018-2022 Chupligin Sergey <neochapay@gmail.com>
 *
 * This library is free software; you can redistribute it and/or
 * modify it under the terms of the GNU Library General Public
 * License as published by the Free Software Foundation; either
 * version 2 of the License, or (at your option) any later version.
 *
 * This library is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
 * Library General Public License for more details.
 *
 * You should have received a copy of the GNU Library General Public License
 * along with this library; see the file COPYING.LIB.  If not, write to
 * the Free Software Foundation, Inc., 51 Franklin Street, Fifth Floor,
 * Boston, MA 02110-1301, USA.
 */

import QtQuick
import Nemo
import Nemo.Controls

import Nemo.Configuration 1.0

import Glacier.Controls.Settings 1.0

Page {
    id:desktopSettingsPage

    headerTools: HeaderToolsLayout { showBackButton: true; title: qsTr("Desktop")}

    ConfigurationValue {
        id: windowedMode
        key: "/home/glacier/windowedMode"
        defaultValue: false
    }

    ConfigurationValue {
        id: statusbarInApps
        key: "/home/glacier/homeScreen/statusbarInApps"
        defaultValue: true
    }

    ConfigurationValue {
        id: alwaysShowSearch
        key: "/home/glacier/appLauncher/alwaysShowSearch"
        defaultValue: true
    }

    // Used only when the search panel is not always shown
    ConfigurationValue {
        id: showSearchOnPull
        key: "/home/glacier/appLauncher/showSearchOnPull"
        defaultValue: true
    }

    ListModel {
        id: searchModeModel
        ListElement { name: qsTr("Always") }
        ListElement { name: qsTr("On pull down") }
        ListElement { name: qsTr("Never") }
    }

    ConfigurationValue {
        id: infinityPager
        key: "/home/glacier/homeScreen/infinityPager"
        defaultValue: false
    }

    ConfigurationValue {
        id: windowAnimation
        key: "/home/glacier/homeScreen/windowAnimation"
        defaultValue: true
    }

    ConfigurationValue {
        id: shadeOnLockscreen
        key: "/home/glacier/homeScreen/shadeOnLockscreen"
        defaultValue: 1
    }

    ListModel {
        id: shadeLockscreenModel
        ListElement { name: qsTr("Never") }
        ListElement { name: qsTr("Notifications only") }
        ListElement { name: qsTr("Full") }
    }

    ConfigurationValue {
        id: orientationLock
        key: "/lipstick/orientationLock"
        defaultValue: "dynamic"
    }

    ListModel {
        id: orientationModel
        ListElement { name: qsTr("Auto"); value: "dynamic" }
        ListElement { name: qsTr("Portrait"); value: "portrait" }
        ListElement { name: qsTr("Landscape"); value: "landscape" }
    }

    property bool _orientationReady: false

    function orientationIndexFromValue(v) {
        for (var i = 0; i < orientationModel.count; ++i) {
            if (orientationModel.get(i).value === v) {
                return i
            }
        }
        return -1
    }

    Component.onCompleted: {
        searchModeRoller.currentIndex = alwaysShowSearch.value ? 0 : (showSearchOnPull.value ? 1 : 2)
        shadeOnLockscreenRoller.currentIndex = shadeOnLockscreen.value
        var orientationIndex = orientationIndexFromValue(orientationLock.value)
        if (orientationIndex >= 0) {
            orientationRoller.currentIndex = orientationIndex
        }
        _orientationReady = true
    }

    Flickable {
        id: desktopSettingsFlickable
        anchors.fill: parent
        contentHeight: windowedModeSettings.height + Theme.itemSpacingLarge * 2

        SettingsColumn{
            id: windowedModeSettings
            spacing: Theme.itemSpacingLarge


            CheckDelegate {
                id: windowedModeCheck
                width: parent.width
                text: qsTr("Enable windowed mode")
                checked: windowedMode.value
                onClicked: windowedMode.value = checked
            }

            CheckDelegate {
                id: statusbarInAppsCheck
                width: parent.width
                text: qsTr("Show status bar in apps")
                checked: statusbarInApps.value
                onClicked: statusbarInApps.value = checked
            }

            GlacierRoller {
                id: searchModeRoller
                width: parent.width
                clip: true
                label: qsTr("Show search panel")
                model: searchModeModel
                delegate: GlacierRollerItem {
                    Text {
                        height: searchModeRoller.itemHeight
                        verticalAlignment: Text.AlignVCenter
                        text: name
                        color: Theme.textColor
                        font.pixelSize: Theme.fontSizeMedium
                        font.bold: (searchModeRoller.activated && searchModeRoller.currentIndex === index)
                    }
                }
                onCurrentIndexChanged: {
                    alwaysShowSearch.value = currentIndex === 0
                    // The launcher can hide an "always" panel; then it comes back on pull
                    showSearchOnPull.value = currentIndex !== 2
                }
            }

            CheckDelegate {
                id: infinityPagerCheck
                width: parent.width
                text: qsTr("Infinite scrolling main screen")
                checked: infinityPager.value
                onClicked: infinityPager.value = checked
            }

            GlacierRoller {
                id: orientationRoller
                width: parent.width
                clip: true
                label: qsTr("Screen orientation")
                model: orientationModel
                delegate: GlacierRollerItem {
                    Text {
                        height: orientationRoller.itemHeight
                        verticalAlignment: Text.AlignVCenter
                        text: name
                        color: Theme.textColor
                        font.pixelSize: Theme.fontSizeMedium
                        font.bold: (orientationRoller.activated && orientationRoller.currentIndex === index)
                    }
                }
                onCurrentIndexChanged: {
                    if (!desktopSettingsPage._orientationReady) {
                        return
                    }
                    var newValue = orientationModel.get(currentIndex).value
                    if (orientationLock.value !== newValue) {
                        orientationLock.value = newValue
                    }
                }
            }

            CheckDelegate {
                id: windowAnimationCheck
                width: parent.width
                text: qsTr("Window animation")
                checked: windowAnimation.value
                onClicked: windowAnimation.value = checked
            }

            GlacierRoller {
                id: shadeOnLockscreenRoller
                width: parent.width
                clip: true
                label: qsTr("Shade on lock screen")
                model: shadeLockscreenModel
                delegate: GlacierRollerItem {
                    Text {
                        height: shadeOnLockscreenRoller.itemHeight
                        verticalAlignment: Text.AlignVCenter
                        text: name
                        color: Theme.textColor
                        font.pixelSize: Theme.fontSizeMedium
                        font.bold: (shadeOnLockscreenRoller.activated && shadeOnLockscreenRoller.currentIndex === index)
                    }
                }
                onCurrentIndexChanged: {
                    shadeOnLockscreen.value = currentIndex
                }
            }

        }
    }
}

