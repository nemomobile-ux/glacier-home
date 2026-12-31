// SPDX-License-Identifier: BSD-3-Clause
import QtQuick

// A notification as lipstick gives it: the remote actions come from C++, their arguments are a QVariantList
QtObject {
    property string appName: "Calendar"
    property string summary: "Meeting"
    property var hints: ({})
    property var timestamp: new Date()
    property real progress: 0
    property bool hasProgress: false
    property bool userRemovable: true
    property list<var> remoteActions
    property int closeCount: 0

    function close() {
        closeCount++
    }
}
