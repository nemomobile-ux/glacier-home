/*
// This file is part of glacier-home, a nice user experience for touchscreens.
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
// Copyright (C) 2012 Jolla Ltd.
// Contact: Vesa Halttunen <vesa.halttunen@jollamobile.com>
// Copyright (C) 2018-2024 Chupligin Sergey <neochapay@gmail.com>
*/
import QtQuick
import Nemo
import Nemo.Controls

import org.nemomobile.lipstick 0.1


Item {
    id: notificationWindow
    property alias summary: summary.text
    property alias body: body.text
    property alias icon: icon
    property alias appName: appName
    property alias summaryLabel: summary
    // The banner turns with the screen like the status bar of the compositor; the window itself is not turned
    readonly property int screenAngle: {
        var a = Screen.angleBetween(Lipstick.compositor.screenOrientation, Screen.primaryOrientation)
        return ((a % 360) + 360) % 360
    }
    readonly property bool turned: screenAngle === 90 || screenAngle === 270
    width: turned ? Lipstick.compositor.quickWindow.height : Lipstick.compositor.quickWindow.width
    height: turned ? Lipstick.compositor.quickWindow.width : Lipstick.compositor.quickWindow.height
    x: (Lipstick.compositor.quickWindow.width - width) / 2
    y: (Lipstick.compositor.quickWindow.height - height) / 2
    rotation: screenAngle

    MouseArea {
        id: notificationArea
        property int notificationHeight: Math.min(parent.width,parent.height)/7
        property int notificationMargin: Theme.itemSpacingSmall
        property int notificationIconSize: Math.min(parent.width,parent.height)/12
        y: -notificationArea.height
        width: notificationWindow.width
        height: notificationArea.notificationHeight

        onClicked: if (notificationPreviewPresenter.notification != null) notificationPreviewPresenter.notification.actionInvoked("default")

        Rectangle {
            id: notificationPreview
            width: notificationWindow.width
            height: notificationArea.notificationHeight
            radius: 32
            color: Theme.backgroundColor

            states: [
                State {
                    name: "show"
                    PropertyChanges {
                        target: notificationArea
                        opacity: 1
                        y: 0
                    }
                    StateChangeScript {
                        name: "notificationShown"
                        script: {
                            notificationTimer.start()
                        }
                    }
                },
                State {
                    name: "hide"
                    PropertyChanges {
                        target: notificationArea
                        opacity: 0
                        y: -notificationArea.height
                    }
                    StateChangeScript {
                        name: "notificationHidden"
                        script: {
                            notificationTimer.stop()
                            notificationPreviewPresenter.showNextNotification()
                        }
                    }
                }
            ]
            transitions: [
                Transition {
                    to: "show"
                    SequentialAnimation {
                        NumberAnimation {
                            properties: "x,y,opacity"
                            easing.type: Easing.InOutQuint
                        }
                        ScriptAction { scriptName: "notificationShown" }
                    }
                },
                Transition {
                    to: "hide"
                    SequentialAnimation {
                        NumberAnimation {
                            properties: "x,y,opacity"
                            easing.type: Easing.InOutQuint
                        }
                        ScriptAction { scriptName: "notificationHidden" }
                    }
                }
            ]

            Timer {
                id: notificationTimer
                interval: 3000
                repeat: false
                onTriggered: notificationPreview.state = "hide"
            }


            NotificationIcon {
                id: icon
                width: notificationArea.notificationIconSize
                height: width
                image: notificationPreviewPresenter.notification && notificationPreviewPresenter.notification.hints
                       ? notificationPreviewPresenter.notification.hints["image-path"] || "" : ""
                appIcon: notificationPreviewPresenter.notification ? notificationPreviewPresenter.notification.appIcon : ""
                anchors{
                    left: parent.left
                    leftMargin: (notificationArea.height-width)/2
                    verticalCenter: parent.verticalCenter
                }
            }

            Rectangle{
                id: label
                color: "transparent"
                width: parent.width - parent.height
                height: parent.height

                clip: true

                anchors {
                    top: parent.top
                    left: icon.right
                    leftMargin: (notificationArea.height-icon.width)/2
                }
                Text {
                    id: appName
                    width: parent.width
                    height: (text === "") ? 0 : undefined
                    font.pixelSize: Theme.fontSizeTiny
                    text: notificationPreviewPresenter.notification ? notificationPreviewPresenter.notification.appName || "" : ""
                    color: Theme.textColor
                    elide: Text.ElideRight
                    anchors {
                        left: parent.left
                        top: parent.top
                        topMargin: (notificationArea.height-icon.width)/4
                    }
                }

                Text {
                    id: summary
                    width:  parent.width
                    height: (text == "") ? 0 : undefined
                    font {
                        pixelSize: Theme.fontSizeMedium
                        bold: true
                    }

                    anchors{
                        left: parent.left
                        top: appName.bottom
                    }

                    text: notificationPreviewPresenter.notification ? notificationPreviewPresenter.notification.previewSummary ? notificationPreviewPresenter.notification.previewSummary : "" : ""
                    color: Theme.textColor
                    clip: true
                    elide: Text.ElideRight
                }

                Text {
                    id: body
                    anchors {
                        top: (summary.text == "") ? undefined : summary.bottom
                        left: (summary.text == "") ? undefined : summary.left
                        right: (summary.text == "") ? undefined : summary.right
                        verticalCenter: (summary.text == "") ? parent.verticalCenter : undefined
                    }
                    font {
                        pixelSize: (summary.text == "") ? Theme.fontSizeMedium : Theme.fontSizeSmall
                        bold: false
                    }
                    width:  parent.width
                    text: notificationPreviewPresenter.notification ? notificationPreviewPresenter.notification.previewBody ? notificationPreviewPresenter.notification.previewBody : "" : ""
                    color: Theme.textColor
                    clip: true
                    elide: Text.ElideRight
                }
            }

            Connections {
                target: notificationPreviewPresenter;
                function onNotificationChanged() {
                    notificationPreview.state = (notificationPreviewPresenter.notification != null) ? "show" : "hide"
                }
            }

            //Hack to only have border radius on the bottom corner, qml doesn't allow per corner radius
            Rectangle{
                anchors.top: parent.top
                height: parent.height/2
                width: parent.width
                color: parent.color
                z:-1
            }
        }
    }
}
