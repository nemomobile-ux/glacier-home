// SPDX-License-Identifier: BSD-3-Clause
import QtQuick

// SailjailAppPermissions of lipstick without sailjaild: the test sets the state, the changes go into it
QtObject {
    enum LaunchAllowed {
        LaunchUnset,
        LaunchAlways,
        LaunchNever
    }

    property string application
    // The harbour apps of the tests have an [X-Sailjail] section, the others get the default profile
    property string mode: application === "" ? "" : application.startsWith("harbour-") ? "Normal" : "Compatibility"
    readonly property bool sandboxed: mode !== "" && mode !== "None"
    property var requested: []
    property var granted: []
    property int launchAllowed: 0
    property string errorText
    // sailjaild refuses changes from users outside the group privileged
    property bool denyChanges: false

    function setGranted(permission, on) {
        if (denyChanges) {
            errorText = "Only an administrator can change the permissions of apps"
            return
        }
        var list = granted.filter(function(item) { return item !== permission })
        if (on) {
            list.push(permission)
        }
        granted = list
    }

    function setLaunchAllowed(allowed) {
        if (denyChanges) {
            errorText = "Only an administrator can change the permissions of apps"
            return
        }
        launchAllowed = allowed
    }

    function askAgain() {
        setLaunchAllowed(0)
    }
}
