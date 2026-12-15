// This file is part of colorful-home, a nice user experience for touchscreens.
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
// Copyright (c) 2026, Jozef Mlich <jmlich83@gmail.com>

import QtQuick

// Follows the launch of one app. isLaunching ends when a window of the app appears or is raised, or after the
// lipstick timeout. That timeout only stops the spinner: on a slow phone the window often comes later. launchFailed()
// is emitted when there is still no window after failureTimeout.
QtObject {
    id: watcher
    // LauncherItem of the app
    property var app
    // Lipstick.compositor
    property var compositor
    // Time from the tap to launchFailed(), in milliseconds. The browser needs about 20 s on the PinePhone.
    property int failureTimeout: 30000

    signal launchFailed()

    function windowAppeared(window) {
        if (!failureTimer.running) {
            return
        }
        var program = app.exec.split(" ")[0].split("/").pop()
        if (window.title == app.title || window.appId == app.fileID.replace(/\.desktop$/, "")
                || window.appId == program) {
            failureTimer.stop()
            app.isLaunching = false
        }
    }

    property Connections compositorConnections: Connections {
        target: watcher.compositor
        function onWindowAdded(window) {
            watcher.windowAppeared(window)
        }
        function onWindowRaised(window) {
            watcher.windowAppeared(window)
        }
    }

    property Connections appConnections: Connections {
        target: watcher.app
        function onIsLaunchingChanged() {
            if (watcher.app.isLaunching) {
                watcher.failureTimer.restart()
            }
        }
    }

    property Timer failureTimer: Timer {
        interval: watcher.failureTimeout
        onTriggered: watcher.launchFailed()
    }
}
