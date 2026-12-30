import QtQuick
import QtTest
import Nemo.Configuration

import "../../src/qml/compositor"

// The status bar over an app: shown by default; switched off, the app windows start at the top of the screen
Item {
    StatusbarInApps {
        id: statusbar
        barHeight: 56
    }

    TestCase {
        name: "StatusbarInApps"

        function cleanup() {
            ConfigurationStore.values = {}
            statusbar.appActive = false
            statusbar.shadeOpen = false
        }

        function test_shownInAppsByDefault() {
            statusbar.appActive = true
            verify(statusbar.shown)
            compare(statusbar.appTop, 56)
            // The app windows keep their place below the bar on the home screen too
            statusbar.appActive = false
            verify(statusbar.shown)
            compare(statusbar.appTop, 56)
        }

        function test_hiddenInAppsBySetting() {
            ConfigurationStore.write("/home/glacier/homeScreen/statusbarInApps", false)
            statusbar.appActive = true
            verify(!statusbar.shown)
            compare(statusbar.appTop, 0)
            // The home screen keeps the bar
            statusbar.appActive = false
            verify(statusbar.shown)
            compare(statusbar.appTop, 0)
        }

        function test_shownWithShade() {
            ConfigurationStore.write("/home/glacier/homeScreen/statusbarInApps", false)
            statusbar.appActive = true
            statusbar.shadeOpen = true
            verify(statusbar.shown)
            // The app does not move while the shade is open
            compare(statusbar.appTop, 0)
        }
    }
}
