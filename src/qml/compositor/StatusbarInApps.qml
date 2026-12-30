// SPDX-FileCopyrightText: 2026 Jozef Mlich <jmlich83@gmail.com>
// SPDX-License-Identifier: MIT

import QtQuick
import Nemo.Configuration

// Whether the status bar shows over an app. By default it does; without it the app windows get its room.
QtObject {
    property bool appActive: false
    // The notification shade shows the status bar above it, also over an app
    property bool shadeOpen: false
    property real barHeight: 0

    readonly property bool shown: !appActive || shadeOpen || showInApps.value
    // The room above the app windows. It does not follow appActive, or every switch between an app and the home
    // screen would resize the windows.
    readonly property real appTop: showInApps.value ? barHeight : 0

    property ConfigurationValue showInApps: ConfigurationValue {
        key: "/home/glacier/homeScreen/statusbarInApps"
        defaultValue: true
    }
}
