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

// Rotates the window of an app that does not follow the screen orientation itself (GTK, plain Qt, Sailfish OS apps).
// Wayland clients announce content that is already rotated with wl_surface.set_buffer_transform; Qt sends it for
// Window.contentOrientation, which Nemo Controls apps set. Until the first rotation both kinds look the same, so the
// client gets a moment to answer. A client that answers later is rotated back.
Item {
    id: windowRotation

    property Item window
    // Angle of the home screen
    property int screenAngle: 0
    // The window is on screen. A hidden client draws nothing, so it cannot answer.
    property bool active: false
    property int answerTimeout: 1000

    property bool _rotatesItself: false
    property bool _needsRotation: false

    function checkContentOrientation() {
        if (window && window.contentOrientation !== Qt.PrimaryOrientation) {
            _rotatesItself = true
        }
    }

    onWindowChanged: checkContentOrientation()

    Connections {
        target: windowRotation.window
        function onContentOrientationChanged() {
            windowRotation.checkContentOrientation()
        }
    }

    Timer {
        interval: windowRotation.answerTimeout
        running: windowRotation.active && windowRotation.screenAngle !== 0
                 && !windowRotation._rotatesItself && !windowRotation._needsRotation
        onTriggered: windowRotation._needsRotation = true
    }

    Binding {
        target: windowRotation.window
        property: "contentRotation"
        value: windowRotation._needsRotation && !windowRotation._rotatesItself ? windowRotation.screenAngle : 0
    }
}
