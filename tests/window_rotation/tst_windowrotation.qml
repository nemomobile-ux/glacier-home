import QtQuick
import QtTest
import "../../src/qml/compositor"

// WindowRotation with a fake LipstickCompositorWindow
Item {
    id: root

    Component {
        id: windowComponent
        Item {
            property int contentOrientation: Qt.PrimaryOrientation
            property int contentRotation: 0
        }
    }

    Component {
        id: rotationComponent
        WindowRotation {
            active: true
            answerTimeout: 200
        }
    }

    TestCase {
        name: "WindowRotation"

        property Item window
        property Item rotation

        function init() {
            window = createTemporaryObject(windowComponent, root)
            rotation = createTemporaryObject(rotationComponent, root, { window: window })
        }

        function test_silentClientIsRotated() {
            rotation.screenAngle = 90
            compare(window.contentRotation, 0)
            tryCompare(window, "contentRotation", 90)

            // The client is known now: no second wait
            rotation.screenAngle = 0
            compare(window.contentRotation, 0)
            rotation.screenAngle = 270
            compare(window.contentRotation, 270)
        }

        function test_clientRotatesItself() {
            rotation.screenAngle = 90
            window.contentOrientation = Qt.InvertedLandscapeOrientation
            wait(400)
            compare(window.contentRotation, 0)

            // Back in portrait it announces nothing, as a client that never rotates
            rotation.screenAngle = 0
            window.contentOrientation = Qt.PrimaryOrientation
            rotation.screenAngle = 90
            wait(400)
            compare(window.contentRotation, 0)
        }

        function test_lateAnswer() {
            rotation.screenAngle = 90
            tryCompare(window, "contentRotation", 90)
            window.contentOrientation = Qt.InvertedLandscapeOrientation
            compare(window.contentRotation, 0)
        }

        function test_hiddenWindowWaits() {
            rotation.active = false
            rotation.screenAngle = 90
            wait(400)
            compare(window.contentRotation, 0)
            rotation.active = true
            tryCompare(window, "contentRotation", 90)
        }

        function test_startsRotated() {
            let started = createTemporaryObject(windowComponent, root,
                                                { contentOrientation: Qt.LandscapeOrientation })
            createTemporaryObject(rotationComponent, root, { window: started, screenAngle: 90 })
            wait(400)
            compare(started.contentRotation, 0)
        }
    }
}
