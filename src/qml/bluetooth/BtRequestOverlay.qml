/****************************************************************************************
**
** Copyright (C) 2026 Chupligin Sergey <neochapay@gmail.com>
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

Rectangle {
    id: root

    property string mac: ""
    property string deviceName: ""
    property string deviceCode: ""

    signal accepted()
    signal rejected()

    width: parent ? parent.width : 0
    height: contentColumn.height + Theme.itemSpacingLarge * 2
    color: Theme.backgroundColor
    radius: Theme.dp(16)
    visible: false
    z: 500

    function show(address, name, code) {
        mac = address
        deviceName = name
        deviceCode = code
        visible = true
        hideTimer.restart()
    }

    function hide() {
        hideTimer.stop()
        visible = false
    }

    Timer {
        id: hideTimer
        interval: 30000
        onTriggered: {
            root.rejected()
            root.hide()
        }
    }

    Column {
        id: contentColumn
        anchors {
            left: parent.left
            right: parent.right
            top: parent.top
            margins: Theme.itemSpacingLarge
        }
        spacing: Theme.itemSpacingSmall

        Label {
            width: parent.width
            text: qsTr("Bluetooth pairing")
            color: Theme.textColor
            font.pixelSize: Theme.fontSizeSmall
            font.bold: true
            wrapMode: Text.WordWrap
        }

        Label {
            width: parent.width
            text: root.deviceName !== "" ? root.deviceName : root.mac
            color: Theme.textColor
            font.pixelSize: Theme.fontSizeMedium
            wrapMode: Text.WordWrap
        }

        Label {
            width: parent.width
            visible: root.deviceCode !== ""
            text: qsTr("Code: ") + root.deviceCode
            color: Theme.textColor
            opacity: 0.8
            font.pixelSize: Theme.fontSizeSmall
            wrapMode: Text.WordWrap
        }

        Row {
            width: parent.width
            spacing: Theme.itemSpacingMedium

            Button {
                width: (parent.width - Theme.itemSpacingMedium) / 2
                text: qsTr("Cancel")
                onClicked: {
                    root.rejected()
                    root.hide()
                }
            }

            Button {
                width: (parent.width - Theme.itemSpacingMedium) / 2
                text: qsTr("Connect")
                primary: true
                onClicked: {
                    root.accepted()
                    root.hide()
                }
            }
        }
    }
}
