/****************************************************************************************
**
** Copyright (C) 2020-2026 Chupligin Sergey <neochapay@gmail.com>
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

import org.nemomobile.lipstick
import org.nemomobile.devicelock
import Nemo.DBus

Item {
    id: root

    property int remainingAttempts
    property AuthenticationInput authenticationInput

    signal authOK()

    implicitWidth: codePadColumn.implicitWidth
    implicitHeight: codePadColumn.implicitHeight
    width: parent ? parent.width : implicitWidth
    height: implicitHeight

    readonly property real keypadSize: Math.min(width, parent ? parent.height : width) * 0.6
    readonly property real keypadSpacing: Theme.itemSpacingLarge
    readonly property real buttonSize: (keypadSize - keypadSpacing * 2) / 3

    SequentialAnimation {
        id: animation
        SequentialAnimation {
            loops: 4
            NumberAnimation {
                target: codePad
                property: "xOffset"
                to: Theme.itemSpacingHuge
                duration: 50
            }
            NumberAnimation {
                target: codePad
                property: "xOffset"
                to: 0
                duration: 50
            }
        }
        NumberAnimation {
            target: codePad
            property: "xOffset"
            to: 0
            duration: 100
        }
    }

    Column {
        id: codePadColumn
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.min(root.width, Theme.itemWidthExtraLarge * 2)
        spacing: Theme.itemSpacingLarge

        Label {
            id: feedbackLabel
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            font.pixelSize: Theme.fontSizeLarge
            font.weight: Font.Light
            color: Theme.textColor
            wrapMode: Text.WordWrap
            text: " "
        }

        Label {
            id: attemptsRemainingLabel
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.textColor
            opacity: 0.7
            visible: text !== " "
            text: " "
        }

        Item {
            id: lockCode
            width: parent.width
            height: Theme.itemHeightExtraLarge

            TextField {
                id: lockCodeField
                anchors {
                    left: parent.left
                    right: parent.right
                    leftMargin: Theme.itemSpacingHuge
                    rightMargin: Theme.itemSpacingHuge
                    verticalCenter: parent.verticalCenter
                }
                readOnly: true
                echoMode: TextInput.PasswordEchoOnEdit
                font.pixelSize: Theme.fontSizeLarge
                color: Theme.textColor
                horizontalAlignment: Text.AlignHCenter
                background: Item { }
            }
        }

        Item {
            id: codePad
            property real xOffset: 0
            width: parent.width
            height: keypadGrid.implicitHeight
            implicitHeight: keypadGrid.implicitHeight

            Grid {
                id: keypadGrid
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.horizontalCenterOffset: codePad.xOffset
                columns: 3
                rowSpacing: root.keypadSpacing
                columnSpacing: root.keypadSpacing

                Repeater {
                    model: ["1", "2", "3", "4", "5", "6", "7", "8", "9", "<", "0", "OK"]

                    delegate: Item {
                        id: button
                        property bool isAction: modelData === "<" || modelData === "OK"
                        property bool isOk: modelData === "OK"
                        property bool isBackspace: modelData === "<"

                        width: root.buttonSize
                        height: width

                        Rectangle {
                            id: buttonBackground
                            anchors.centerIn: parent
                            width: parent.width
                            height: parent.height
                            radius: width / 2
                            color: button.isOk ? Theme.accentColor : Theme.backgroundColor
                            opacity: button.isOk ? 0.9 : 0.25
                            border.width: button.isAction ? 0 : 1
                            border.color: Qt.rgba(Theme.textColor.r, Theme.textColor.g, Theme.textColor.b, 0.10)

                            Behavior on color {
                                ColorAnimation { duration: 120 }
                            }
                            Behavior on opacity {
                                NumberAnimation { duration: 120 }
                            }
                        }

                        Text {
                            id: numLabel
                            anchors.centerIn: parent
                            text: modelData
                            font.pixelSize: button.isAction ? Theme.fontSizeMedium : Theme.fontSizeExtraLarge
                            font.weight: button.isAction ? Font.Medium : Font.Light
                            color: button.isOk ? Theme.backgroundColor : Theme.textColor
                        }

                        MouseArea {
                            anchors.fill: parent

                            onPressed: {
                                buttonBackground.opacity = button.isOk ? 1.0 : 0.45
                                if (!button.isOk) {
                                    buttonBackground.color = Theme.accentColor
                                }
                            }

                            onReleased: {
                                buttonBackground.color = button.isOk ? Theme.accentColor : Theme.backgroundColor
                                buttonBackground.opacity = button.isOk ? 0.9 : 0.25
                            }

                            onCanceled: {
                                buttonBackground.color = button.isOk ? Theme.accentColor : Theme.backgroundColor
                                buttonBackground.opacity = button.isOk ? 0.9 : 0.25
                            }

                            onClicked: {
                                feedbackLabel.text = " "
                                attemptsRemainingLabel.text = " "
                                if (!button.isAction) {
                                    lockCodeField.insert(lockCodeField.cursorPosition, numLabel.text)
                                } else if (button.isOk) {
                                    authenticationInput.enterSecurityCode(lockCodeField.text)
                                    lockCodeField.text = ""
                                } else if (button.isBackspace) {
                                    lockCodeField.text = lockCodeField.text.slice(0, -1)
                                }
                            }

                            onPressAndHold: {
                                if (button.isBackspace) {
                                    lockCodeField.text = ""
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    function displayFeedback(feedback, data) {
        switch (feedback) {
        case AuthenticationInput.EnterSecurityCode:
            feedbackLabel.text = qsTr("Enter security code")
            break
        case AuthenticationInput.IncorrectSecurityCode:
            feedbackLabel.text = qsTr("Incorrect code")
            if (authenticationInput.maximumAttempts !== -1) {
                attemptsRemainingLabel.text = qsTr("(" + (authenticationInput.maximumAttempts - data.attemptsRemaining)
                                                   + "/" + authenticationInput.maximumAttempts + ")")
            }
            animation.start()
            break
        case AuthenticationInput.TemporarilyLocked:
            feedbackLabel.text = qsTr("Temporarily locked")
            break
        }
    }

    onVisibleChanged: {
        if (!visible) {
            lockCodeField.text = ""
            feedbackLabel.text = " "
            attemptsRemainingLabel.text = " "
        }
    }

    Connections {
        target: root.authenticationInput

        function onFeedback(feedback, data) {
            root.displayFeedback(feedback, data)
        }

        function onAuthenticationEnded(confirmed) {
            if (confirmed) {
                authOK()
            }
        }
    }
}
