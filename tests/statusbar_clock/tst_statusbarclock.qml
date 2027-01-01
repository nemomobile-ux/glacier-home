// SPDX-License-Identifier: BSD-3-Clause
import QtQuick
import QtTest
import Nemo.Time
import "../../src/qml/statusbar"

// The status bar clock changes with the wall clock, not up to a minute later on a timer of its own
Item {
    width: 400
    height: 100

    StatusbarClock {
        id: clock
        height: 40
        fontPixelSize: 30
    }

    TestCase {
        name: "StatusbarClock"
        when: windowShown

        function test_followsWallClock() {
            const hours = findChild(clock, "hours")
            compare(hours.text, "09:05")
            FakeTime.now = new Date(2026, 11, 18, 9, 6, 0)
            compare(hours.text, "09:06")
        }
    }
}
