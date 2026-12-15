import QtQuick
import QtTest
import "../../src/qml/compositor"

Item {
    id: root
    width: 360
    height: 720

    Component {
        id: buttonComponent
        RotateButton {
            orientationLock: "portrait"
            sensorOrientation: Qt.PortraitOrientation
            displayTime: 300
        }
    }

    SignalSpy {
        id: lockSpy
        signalName: "lockRequested"
    }

    TestCase {
        name: "RotateButton"
        when: windowShown

        property Item button

        function init() {
            button = createTemporaryObject(buttonComponent, root)
            lockSpy.target = button
            lockSpy.clear()
            compare(button.visible, false)
        }

        function test_turnOffersLock_data() {
            return [
                { tag: "left", lock: "portrait", sensor: Qt.LandscapeOrientation, offered: "landscape" },
                { tag: "right", lock: "portrait", sensor: Qt.InvertedLandscapeOrientation,
                  offered: "landscape-inverted" },
                { tag: "back to portrait", lock: "landscape", sensor: Qt.PortraitOrientation, offered: "portrait" }
            ]
        }

        function test_turnOffersLock(data) {
            button.sensorOrientation = Qt.InvertedPortraitOrientation
            button.orientationLock = data.lock
            button.sensorOrientation = data.sensor
            compare(button.visible, true)
            mouseClick(button)
            compare(lockSpy.count, 1)
            compare(lockSpy.signalArguments[0][0], data.offered)

            // The new lock hides the button
            button.orientationLock = data.offered
            compare(button.visible, false)
        }

        function test_hidesAfterTime() {
            button.sensorOrientation = Qt.LandscapeOrientation
            compare(button.visible, true)
            tryCompare(button, "visible", false)
            compare(lockSpy.count, 0)
        }

        function test_turnBackHides() {
            button.sensorOrientation = Qt.LandscapeOrientation
            button.sensorOrientation = Qt.PortraitOrientation
            compare(button.visible, false)
        }

        function test_notShown_data() {
            return [
                { tag: "not locked", lock: "dynamic", sensor: Qt.LandscapeOrientation },
                { tag: "no lock value", lock: "", sensor: Qt.LandscapeOrientation },
                { tag: "upside down", lock: "portrait", sensor: Qt.InvertedPortraitOrientation },
                { tag: "undefined", lock: "portrait", sensor: Qt.PrimaryOrientation },
                { tag: "already locked to it", lock: "landscape", sensor: Qt.LandscapeOrientation }
            ]
        }

        function test_notShown(data) {
            button.orientationLock = data.lock
            button.sensorOrientation = data.sensor
            compare(button.visible, false)
        }

        function test_lockInSettingsDoesNotShow() {
            button.orientationLock = "dynamic"
            button.sensorOrientation = Qt.LandscapeOrientation
            button.orientationLock = "portrait"
            compare(button.visible, false)
        }

        function test_corner_data() {
            return [
                { tag: "portrait", angle: 0, right: true, bottom: true },
                { tag: "landscape", angle: 90, right: false, bottom: true },
                { tag: "landscape-inverted", angle: 270, right: true, bottom: false }
            ]
        }

        function test_corner(data) {
            button.deviceAngle = data.angle
            compare(button.x, data.right ? root.width - button.width : 0)
            compare(button.y, data.bottom ? root.height - button.height : 0)
        }
    }
}
