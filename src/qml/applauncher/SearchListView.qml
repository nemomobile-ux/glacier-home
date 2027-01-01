/****************************************************************************************
**
** Copyright (c) 2017, Eetu Kahelin
** Copyright (c) 2018-2025, Chupligin Sergey
** All rights reserved.
**
** You may use this file under the terms of BSD license as follows:
**
** Redistribution and use in source and binary forms, with or without
** modification, are permitted provided that the following conditions are met:
**     * Redistributions of source code must retain the above copyright
**       notice, this list of conditions and the following disclaimer.
**     * Redistributions in binary form must reproduce the above copyright
**       notice, this list of conditions and the following disclaimer in the
**       documentation and/or other materials provided with the distribution.
**     * Neither the name of the author nor the
**       names of its contributors may be used to endorse or promote products
**       derived from this software without specific prior written permission.
**
** THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS" AND
** ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE IMPLIED
** WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE
** DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDERS OR CONTRIBUTORS BE LIABLE FOR
** ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES
** (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES;
** LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND
** ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT
** (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF THIS
** SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
**
****************************************************************************************/
import QtQuick
import Nemo
import Nemo.Controls
import Nemo.DBus

import org.nemomobile.lipstick
import org.nemomobile.glacier

Item {
    id: searchList
    // Active, it reaches up to the top of the launcher; its bottom and so the field stay where they are
    height: searchActive ? (parent ? parent.height - anchors.bottomMargin : 0)
                         : (searchRow.height + Theme.itemSpacingLarge * 2)

    property alias searchField: searchField
    property alias searchString: searchField.text
    property bool searchActive: searchField.activeFocus || searchField.text.length > 0
    // Only a keyboard that is really shown moves the field
    property real keyboardMargin: Qt.inputMethod.visible ? Qt.inputMethod.keyboardRectangle.height : 0
    // Text not yet committed by the keyboard counts too
    property bool fieldEmpty: searchField.text.length === 0 && searchField.preeditText.length === 0

    GlacierSearchModel {
        id: searchModel
    }

    DBusInterface {
        id: callingIface
        bus: DBus.SessionBus
    }

    // The app of a search result. Apps in launcher folders are not in the top level of the drawer model.
    function findApp(desktopFile) {
        var apps = launcherModel.allItems
        for (var i = 0; i < apps.itemCount; i++) {
            if (apps.get(i).filePath === desktopFile) {
                return apps.get(i)
            }
        }
        return null
    }

    function cleanup() {
        searchField.focus = false
        appLauncher.searchString = ""
        searchField.text = ""
    }

    // Deleting the last letter ends the search, as a tap beside the field does
    onFieldEmptyChanged: {
        if (fieldEmpty) {
            searchField.focus = false
        }
    }

    onSearchActiveChanged: {
        if (!searchActive) {
            searchField.focus = false
        }
    }

    Connections {
        target: Lipstick.compositor
        function onAppActiveChanged() {
            if (Lipstick.compositor && Lipstick.compositor.appActive) {
                searchList.cleanup()
            }
        }
    }

    // A tap beside the field and the results ends the search
    TapHandler {
        enabled: searchList.searchActive
        onTapped: function(eventPoint) {
            if (!searchBackground.contains(searchBackground.mapFromItem(searchList, eventPoint.position))) {
                searchList.cleanup()
            }
        }
    }

    ListView {
        id: searchResultListView
        anchors {
            top: parent.top
            left: parent.left
            right: parent.right
            bottom: searchRow.top
            topMargin: statusbar.height + Theme.itemSpacingSmall
            bottomMargin: Theme.itemSpacingSmall
        }
        clip: true
        visible: searchModel.count > 0 && searchField.text.length > 0
        // A list that flicks takes every press; a short one lets a tap below the results through
        interactive: contentHeight > height

        section.property: 'category'
        section.delegate: Component{
            id: sectionHeading
            Rectangle {
                width: searchResultListView.width
                height: Theme.itemHeightMedium
                color: "transparent"

                Text {
                    id: sectionText
                    text: section
                    font.capitalization: Font.AllUppercase
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.textColor
                    anchors{
                        left: parent.left
                        leftMargin: Theme.itemSpacingSmall
                        verticalCenter: parent.verticalCenter
                    }
                }

                Rectangle{
                    id: line
                    height: 1
                    color: Theme.textColor
                    width: searchResultListView.width-sectionText.width-Theme.itemHeightExtraSmall
                    anchors{
                        left: sectionText.right
                        leftMargin: Theme.itemSpacingSmall
                        verticalCenter: sectionText.verticalCenter
                    }
                }
            }
        }

        model: searchModel

        delegate: Item {
            id: resultItem
            width: searchResultListView.width
            height: Theme.itemHeightExtraLarge * 1.2

            Rectangle {
                anchors.fill: parent
                color: Theme.textColor
                opacity: 0.07
                visible: mouse.pressed
            }

            Image {
                id: iconImage
                width: parent.height - Theme.itemSpacingMedium
                height: width
                source: iconSource
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left
                anchors.leftMargin: Theme.itemSpacingLarge
                onStatusChanged: {
                    if (iconImage.status == Image.Error) {
                        iconImage.source = "/usr/share/glacier-home/qml/theme/default-icon.png"
                    }
                }
            }

            Spinner {
                id: spinner
                anchors {
                    centerIn: iconImage
                }
                width: height
                height: parent.height - Theme.itemSpacingHuge
                enabled: false

                Connections {
                    target: Lipstick.compositor
                    function onWindowAdded(window) {
                        if (window.category == "" && window.title !== "Home") {
                            spinner.stop()
                        }
                    }
                }
            }

            Item {
                id: labelWrapper
                anchors {
                    left: iconImage.right
                    leftMargin: Theme.itemSpacingLarge
                    right: parent.right
                    verticalCenter: parent.verticalCenter
                    rightMargin: Theme.itemSpacingLarge
                }
                height: labelWrapper.childrenRect.height

                Label {
                    id: mainLabel
                    text: iconTitle
                    anchors {
                        left: parent.left
                        right: parent.right
                    }
                    font.pixelSize: Theme.fontSizeMedium
                    color: Theme.textColor
                    elide: Text.ElideRight
                    verticalAlignment: Text.AlignVCenter
                }

                Label {
                    id: extraLabel
                    text: extraCaption ? extraCaption : action.type === "exec" ? qsTr("Open %1").arg(iconTitle) : ""
                    anchors {
                        top: mainLabel.bottom
                        left: mainLabel.left
                    }
                    font.pixelSize: Theme.fontSizeTiny
                    color: Theme.textColor
                    elide: Text.ElideRight
                    verticalAlignment: Text.AlignVCenter
                }
            }

            // x and y in this item: where the app window grows from
            function activate(x, y) {
                if (action.type == "exec") {
                    var app = searchList.findApp(action.desktop_file)
                    if (!app) {
                        console.warn("App not found: " + action.desktop_file)
                        return
                    }
                    var winId = switcher.switchModel.windowIdForApp(app)
                    var p = resultItem.mapToItem(null, x, y)
                    if (Lipstick.compositor && Lipstick.compositor.setClickCoordinate) {
                        Lipstick.compositor.setClickCoordinate(Qt.point(p.x, p.y))
                    }
                    if (winId == 0 && !app.isLaunching) {
                        app.launchApplication()
                    } else if (winId != 0) {
                        Lipstick.compositor.windowToFront(winId)
                    }
                    searchList.cleanup()
                } else if (action.type == "dbus") {
                    callingIface.service = action.dbus_service
                    callingIface.path = action.dbus_path
                    callingIface.iface = action.dbus_iface

                    callingIface.call(action.dbus_call, action.dbus_params)
                    searchList.cleanup()
                } else {
                    console.warn("Wrong action type:" + action.type)
                }
            }

            MouseArea {
                id: mouse
                anchors.fill: parent
                onClicked: function(event) {
                    resultItem.activate(event.x, event.y)
                }
            }
        }
    }

    Rectangle {
        id: searchBackground
        anchors {
            fill: searchRow
            leftMargin: -Theme.itemSpacingMedium
            rightMargin: -Theme.itemSpacingMedium
            topMargin: -Theme.itemSpacingSmall
            bottomMargin: -Theme.itemSpacingSmall
        }
        radius: height / 2
        color: Theme.textColor
        opacity: 0.10
        visible: searchList.visible
    }

    Row {
        id: searchRow
        width: parent.width * 0.75
        height: Theme.itemHeightMedium
        spacing: Theme.itemSpacingMedium
        anchors {
            left: parent.left
            right: parent.right
            bottom: parent.bottom
            leftMargin: parent.width * 0.125
            rightMargin: parent.width * 0.125
            bottomMargin: searchList.keyboardMargin + Theme.itemSpacingExtraSmall
        }

        Image {
            id: searchIcon
            anchors.verticalCenter: parent.verticalCenter
            width: height
            height: searchField.height
            fillMode: Image.PreserveAspectFit
            source: "image://theme/search"
        }

        TextField {
            id: searchField
            width: parent.width - searchIcon.width - Theme.itemSpacingMedium
            placeholderText: qsTr("Search")

            onTextChanged: {
                if (searchField.text.length > 0) {
                    searchModel.search(searchField.text)
                }
            }

            // Enter opens the result when there is only one
            onAccepted: {
                if (searchResultListView.visible && searchResultListView.count === 1) {
                    searchResultListView.forceLayout()
                    let item = searchResultListView.itemAtIndex(0)
                    item.activate(item.width / 2, item.height / 2)
                }
            }

            placeholderTextColor: Theme.textColor
        }
    }
}
