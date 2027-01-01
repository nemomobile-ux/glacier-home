// SPDX-License-Identifier: BSD-3-Clause
import QtQuick

// Answers the calls of org.nemomobile.location.Settings from LocationDaemon
QtObject {
    property int bus
    property string service
    property string path
    property string iface

    function typedCall(method, args, callback) {
        if (method === "GetLocationEnabled")
            callback(LocationDaemon.enabled)
    }

    function call(method, args) {
        if (method === "SetLocationEnabled")
            LocationDaemon.enabled = args[0]
    }
}
