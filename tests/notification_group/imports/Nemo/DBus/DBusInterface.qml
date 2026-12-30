// SPDX-License-Identifier: BSD-3-Clause
import QtQuick

// Records the calls instead of sending them
QtObject {
    property string service
    property string path
    property string iface
    property var calls: []

    function call(method, args) {
        calls.push({ method: method, args: args })
    }
}
