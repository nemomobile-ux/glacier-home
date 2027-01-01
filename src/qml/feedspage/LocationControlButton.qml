/*
 * Copyright (C) 2020-2026 Chupligin Sergey <neochapay@gmail.com>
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
import Nemo.Controls
import Nemo.DBus

// The main switch of the location settings page in glacier-settings
ControlButton {
    id: locationButton

    image: "image://theme/map-marker-alt"
    assignedSettingsPage: "location"

    activated: locationEnabled

    property bool locationEnabled: true

    DBusInterface {
        id: locationSettings
        bus: DBus.SystemBus
        service: "org.nemomobile.location"
        path: "/org/nemomobile/location/settings"
        iface: "org.nemomobile.location.Settings"
    }

    function refresh() {
        locationSettings.typedCall('GetLocationEnabled', [], function(result) {
            locationButton.locationEnabled = result
        })
    }

    Component.onCompleted: refresh()

    // glacier-settings can change the setting too
    Timer {
        interval: 2000
        repeat: true
        running: locationButton.visible
        triggeredOnStart: true
        onTriggered: locationButton.refresh()
    }

    onClicked: {
        var next = !locationButton.locationEnabled
        locationButton.locationEnabled = next
        locationSettings.call('SetLocationEnabled', [next])
    }
}
