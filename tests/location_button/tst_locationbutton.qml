// SPDX-License-Identifier: BSD-3-Clause
import QtQuick
import QtTest
import org.nemomobile.systemsettings
import "../../src/qml/feedspage"

// The location quick setting switches the location setting of glacier-settings (LocationSettings) and shows it
Item {
    id: root
    width: 200
    height: 200

    LocationControlButton {
        id: button
    }

    // The settings page
    LocationSettings {
        id: settingsPage
    }

    TestCase {
        name: "LocationButton"
        when: windowShown

        function test_clickSwitchesLocation() {
            settingsPage.locationEnabled = false
            compare(button.activated, false)
            mouseClick(button)
            compare(settingsPage.locationEnabled, true)
            compare(button.activated, true)
            mouseClick(button)
            compare(settingsPage.locationEnabled, false)
            compare(button.activated, false)
        }

        function test_followsSettingsPage() {
            settingsPage.locationEnabled = true
            compare(button.activated, true)
            settingsPage.locationEnabled = false
            compare(button.activated, false)
        }
    }
}
