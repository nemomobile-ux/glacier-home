import QtQuick
import QtTest
import "../../src/qml"

Item {
    id: root
    width: 800
    height: 1280

    // Replace the objects of the home screen that the switcher uses
    Item {
        id: statusbar
        height: 56
    }

    Item {
        id: lockScreen
    }

    Component {
        id: switcherComponent
        AppSwitcher {
            anchors.fill: parent
        }
    }

    TestCase {
        name: "SwitcherEmptyTap"
        when: windowShown

        // Without apps the switcher shows "No recent apps"; a tap anywhere closes it, as a tap on the background
        function test_tapClosesEmptySwitcher_data() {
            return [
                { tag: "middle", x: 0.5, y: 0.5 },
                { tag: "upper part", x: 0.5, y: 0.3 },
                { tag: "lower part", x: 0.3, y: 0.8 }
            ]
        }

        function test_tapClosesEmptySwitcher(data) {
            const switcher = createTemporaryObject(switcherComponent, root)
            switcher.open()
            waitForRendering(switcher)
            mouseClick(root, root.width * data.x, root.height * data.y)
            compare(switcher.opened, false)
        }
    }
}
