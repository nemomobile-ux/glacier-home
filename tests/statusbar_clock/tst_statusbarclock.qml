// SPDX-License-Identifier: BSD-3-Clause
import QtQuick
import QtTest
import Nemo
import "../../src/qml/statusbar"

Item {
    id: root
    width: 360
    height: 720

    Component {
        id: clockComponent
        StatusbarClock {
            time: new Date(2026, 11, 26, 9, 5)
        }
    }

    TestCase {
        name: "StatusbarClock"
        when: windowShown

        // The font of the theme follows the display scale setting
        function test_themeFontSize() {
            let clock = createTemporaryObject(clockComponent, root, { height: 50, barHeight: 100 })
            compare(clock.font.pixelSize, Theme.fontSizeSmall)
        }

        function test_fitsTheBar() {
            let clock = createTemporaryObject(clockComponent, root, { height: 5, barHeight: 10 })
            compare(clock.font.pixelSize, 10)
        }

        function test_time() {
            let clock = createTemporaryObject(clockComponent, root, { height: 20 })
            compare(clock.children[0].text, "09:05")
            verify(clock.width > 0)
        }
    }
}
