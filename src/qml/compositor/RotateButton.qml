// Copyright (C) 2026 Jozef Mlich <jmlich83@gmail.com>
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


import QtQuick
import Nemo
import Nemo.Controls

// Shown for a few seconds in a corner when the rotation is locked and the device is turned. A tap changes the lock to
// the new orientation, as in Android and Ubuntu Touch.
Item {
    id: rotateButton

    // "dynamic" (or not set), "portrait", "portrait-inverted", "landscape", "landscape-inverted"
    property string orientationLock: "dynamic"
    // Qt.PrimaryOrientation when the sensor does not know; lipstick keeps the last orientation of a flat device
    property int sensorOrientation: Qt.PrimaryOrientation
    property int displayTime: 5000

    // Lock value that a tap sets, empty when the button is hidden
    property string offeredLock: ""
    // Angle of the device against the screen, to draw the button upright for the user
    property int deviceAngle: 0

    signal lockRequested(string lock)

    // The corner at the bottom right as the user holds the device
    x: deviceAngle === 90 ? 0 : parent.width - width
    y: deviceAngle === 270 ? 0 : parent.height - height
    width: Theme.itemHeightExtraLarge * 1.5
    height: width
    visible: offeredLock !== ""

    Accessible.role: Accessible.Button
    Accessible.name: qsTr("Rotate the screen")
    Accessible.onPressAction: lockRequested(offeredLock)

    // Upside down is not offered, as in Android
    function lockForOrientation(orientation) {
        switch (orientation) {
        case Qt.PortraitOrientation:
            return "portrait"
        case Qt.LandscapeOrientation:
            return "landscape"
        case Qt.InvertedLandscapeOrientation:
            return "landscape-inverted"
        default:
            return ""
        }
    }

    // Only a turn of the device shows the button, not a change of the lock in Settings
    onSensorOrientationChanged: {
        const locked = orientationLock !== "" && orientationLock !== "dynamic"
        const lock = lockForOrientation(sensorOrientation)
        offeredLock = locked && lock !== orientationLock ? lock : ""
        hideTimer.restart()
    }
    onOrientationLockChanged: offeredLock = ""

    Timer {
        id: hideTimer
        interval: rotateButton.displayTime
        onTriggered: rotateButton.offeredLock = ""
    }

    Rectangle {
        anchors.centerIn: parent
        width: Theme.itemHeightExtraLarge
        height: width
        radius: width / 2
        color: mouseArea.pressed ? Theme.accentColor : Theme.backgroundColor
        border.width: 1
        border.color: Theme.accentColor

        NemoIcon {
            anchors.centerIn: parent
            width: Theme.itemHeightMedium
            height: width
            rotation: rotateButton.deviceAngle
            source: "image://theme/sync-alt"
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        onClicked: rotateButton.lockRequested(rotateButton.offeredLock)
    }
}
