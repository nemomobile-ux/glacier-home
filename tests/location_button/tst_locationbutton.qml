// SPDX-License-Identifier: BSD-3-Clause
import QtQuick
import QtTest
import Nemo.DBus
import "../../src/qml/feedspage"

// The location quick setting switches the location setting of the location service and shows it
Item {
    id: root
    width: 200
    height: 200

    Component {
        id: buttonComponent
        LocationControlButton {}
    }

    TestCase {
        name: "LocationButton"
        when: windowShown

        function test_clickSwitchesLocation() {
            LocationDaemon.enabled = false
            const button = createTemporaryObject(buttonComponent, root)
            compare(button.activated, false)
            mouseClick(button)
            compare(LocationDaemon.enabled, true)
            compare(button.activated, true)
            mouseClick(button)
            compare(LocationDaemon.enabled, false)
            compare(button.activated, false)
        }

        // glacier-settings or another program changes the setting
        function test_followsService() {
            LocationDaemon.enabled = true
            const button = createTemporaryObject(buttonComponent, root)
            compare(button.activated, true)
            // After the first read
            wait(100)
            LocationDaemon.enabled = false
            tryCompare(button, "activated", false)
        }
    }
}
