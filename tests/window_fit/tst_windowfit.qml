import QtQuick
import QtTest
import "../../src/qml/compositor"

// WindowFitAppArea with a fake LipstickCompositorWindow on a 1280x800 screen with a 56 px status bar
Item {
    id: root

    Component {
        id: windowComponent
        Item {
            // Sizes given to resize(), as lipstick sends them to the client
            property var resized: []
            function resize(size) {
                resized.push(Qt.size(size.width, size.height))
            }
        }
    }

    Component {
        id: fitComponent
        WindowFitAppArea {
            screenSize: Qt.size(1280, 800)
            areaSize: Qt.size(1280, 744)
        }
    }

    TestCase {
        name: "WindowFitAppArea"

        function createWindow(width, height) {
            return createTemporaryObject(windowComponent, root, { width: width, height: height })
        }

        // The first buffer has the size of the app area; lipstick's maximize makes it as big as the screen later
        function test_lateMaximize() {
            const window = createWindow(1280, 744)
            createTemporaryObject(fitComponent, root, { window: window })
            compare(window.resized, [])
            window.height = 800
            compare(window.resized, [Qt.size(1280, 744)])
        }

        function test_maximizedAtStart() {
            const window = createWindow(1280, 800)
            createTemporaryObject(fitComponent, root, { window: window })
            compare(window.resized, [Qt.size(1280, 744)])
        }

        function test_smallWindowKeepsItsSize() {
            const window = createWindow(600, 400)
            createTemporaryObject(fitComponent, root, { window: window })
            window.width = 700
            compare(window.resized, [])
        }

        // Later the app may go fullscreen, e.g. for a video
        function test_onlyOnce() {
            const window = createWindow(1280, 800)
            createTemporaryObject(fitComponent, root, { window: window })
            window.height = 744
            window.height = 800
            compare(window.resized, [Qt.size(1280, 744)])
        }

        // Not an app window: an alarm covers the whole screen
        function test_disabled() {
            const window = createWindow(1280, 800)
            createTemporaryObject(fitComponent, root, { window: window, enabled: false })
            compare(window.resized, [])
        }
    }
}
