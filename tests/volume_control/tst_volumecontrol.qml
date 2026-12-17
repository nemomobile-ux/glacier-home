import QtQuick
import QtTest
import org.nemomobile.lipstick
import "../../src/qml/volumecontrol"

Item {
    id: root
    width: 360
    height: 720

    // Replaces the object of lipstick
    QtObject {
        id: volumeControl
        property int volume: 50
        property int maximumVolume: 100
        property bool windowVisible: false
        signal volumeKeyPressed(int key)
        signal volumeKeyReleased(int key)
    }

    QtObject {
        id: fileUtils
        function getScreenshotPath() { return "/tmp/screenshot.png" }
    }

    Component {
        id: windowComponent
        VolumeControl {}
    }

    TestCase {
        name: "VolumeControl"
        when: windowShown

        property Item volumeWindow

        function init() {
            failOnWarning(/Error|Unable to assign/)
            Lipstick.screenshots = 0
            volumeControl.volume = 50
            volumeControl.maximumVolume = 100
            volumeControl.windowVisible = false
            volumeWindow = createTemporaryObject(windowComponent, root)
        }

        function press(key) {
            volumeControl.volumeKeyPressed(key)
        }

        function release(key) {
            volumeControl.volumeKeyReleased(key)
        }

        function test_step_data() {
            return [
                { tag: "up", key: Qt.Key_VolumeUp, maximum: 100, before: 50, after: 55 },
                { tag: "down", key: Qt.Key_VolumeDown, maximum: 100, before: 50, after: 45 },
                { tag: "not over the maximum", key: Qt.Key_VolumeUp, maximum: 100, before: 98, after: 100 },
                { tag: "not below zero", key: Qt.Key_VolumeDown, maximum: 100, before: 2, after: 0 },
                { tag: "few steps", key: Qt.Key_VolumeUp, maximum: 10, before: 5, after: 6 }
            ]
        }

        function test_step(data) {
            volumeControl.maximumVolume = data.maximum
            volumeControl.volume = data.before
            press(data.key)
            compare(volumeControl.volume, data.after)
            verify(volumeControl.windowVisible)
            release(data.key)
        }

        function test_longPressDownMutes() {
            press(Qt.Key_VolumeDown)
            wait(2100)
            release(Qt.Key_VolumeDown)
            compare(volumeControl.volume, 0)
        }

        // Louder only in steps: a jump to the maximum could hurt with headphones
        function test_longPressUpGoesInSteps() {
            press(Qt.Key_VolumeUp)
            wait(2100)
            release(Qt.Key_VolumeUp)
            verify(volumeControl.volume >= 60)
            verify(volumeControl.volume <= 75)
        }

        // A released key must not count as pressed: one long press after both keys took a screenshot
        function test_releasedKeys() {
            press(Qt.Key_VolumeUp)
            release(Qt.Key_VolumeUp)
            press(Qt.Key_VolumeDown)
            compare(volumeWindow.upPress, false)
            wait(2200)
            release(Qt.Key_VolumeDown)
            compare(Lipstick.screenshots, 0)
            compare(volumeControl.volume, 0)
        }

        function test_bothKeysTakeScreenshot() {
            press(Qt.Key_VolumeUp)
            press(Qt.Key_VolumeDown)
            wait(2200)
            release(Qt.Key_VolumeUp)
            release(Qt.Key_VolumeDown)
            compare(Lipstick.screenshots, 1)
        }
    }
}
