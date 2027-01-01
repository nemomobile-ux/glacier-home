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

// lipstick starts each app window maximized at the size of the screen. A client may draw its first buffer at its own
// size before it takes that configure, so the window can grow to the screen only after onWindowAdded. The first time
// the window is as big as the screen, it gets the app area below the status bar, or its bottom is below the screen
// edge. Only once: later the app may ask for fullscreen (a video), which the home screen cannot tell apart.
Item {
    id: windowFit

    property Item window
    property size screenSize
    property size areaSize

    property bool _done: false

    function fit() {
        if (!enabled || !window) {
            return
        }
        if (!_done) {
            if (window.width >= screenSize.width && window.height >= screenSize.height) {
                _done = true
                if (window.width !== areaSize.width || window.height !== areaSize.height) {
                    window.resize(areaSize)
                }
            }
            return
        }
        // After the first fit, keep the window inside the app area (e.g. rotation).
        if (window.width > areaSize.width || window.height > areaSize.height) {
            window.resize(areaSize)
        }
    }

    // Not in onWindowChanged: during the creation enabled may not have its value yet
    Component.onCompleted: fit()
    onEnabledChanged: fit()
    onAreaSizeChanged: fit()

    Connections {
        target: windowFit.window
        function onWidthChanged() {
            windowFit.fit()
        }
        function onHeightChanged() {
            windowFit.fit()
        }
    }
}
