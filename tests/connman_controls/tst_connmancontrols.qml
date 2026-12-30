// SPDX-License-Identifier: BSD-3-Clause
import QtQuick
import QtTest
import "../../src/qml/feedspage"

// The Wi-Fi and network quick settings follow a TechnologyServiceModel of Connman
Item {
    id: root
    width: 200
    height: 200

    WiFiControlButton {
        id: wifiButton
    }

    NetworkControlButton {
        id: networkButton
        networkingModel: "cellular"
    }

    TestCase {
        name: "ConnmanControls"
        when: windowShown

        function technologyModel(button) {
            for (let i = 0; i < button.resources.length; ++i) {
                if (button.resources[i].technologiesChanged !== undefined) {
                    return button.resources[i]
                }
            }
            return null
        }

        function test_wifiFollowsPowered() {
            const model = technologyModel(wifiButton)
            verify(model)
            compare(model.name, "wifi")
            model.powered = true
            compare(wifiButton.activated, true)
            model.powered = false
            compare(wifiButton.activated, false)
        }

        function test_networkFollowsConnected() {
            const model = technologyModel(networkButton)
            verify(model)
            compare(model.name, "cellular")
            model.powered = true
            model.connected = true
            compare(networkButton.activated, true)
            model.connected = false
            compare(networkButton.activated, false)
        }
    }
}
