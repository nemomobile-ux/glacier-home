import QtQuick
import QtTest
import Nemo.Mce
import "../../src/qml/statusbar"

Item {
    id: root
    width: 360
    height: 720

    // BatteryIndicator takes its size from the status bar
    Item {
        id: statusbarRight
        height: 20
    }

    Component {
        id: indicatorComponent
        BatteryIndicator {}
    }

    TestCase {
        name: "BatteryIndicator"
        when: windowShown

        function init() {
            MceTestState.valid = true
            MceTestState.percent = 80
        }

        function test_shownWithBattery() {
            let indicator = createTemporaryObject(indicatorComponent, root)
            compare(indicator.visible, true)
            compare(indicator.chargeValue, 4)
        }

        function test_hiddenWithoutBattery_data() {
            return [
                { tag: "no battery", valid: true, percent: -1 },
                { tag: "no reply from mce", valid: false, percent: 0 }
            ]
        }

        function test_hiddenWithoutBattery(data) {
            MceTestState.valid = data.valid
            MceTestState.percent = data.percent
            let indicator = createTemporaryObject(indicatorComponent, root)
            compare(indicator.visible, false)
        }

        function test_showsWhenBatteryAppears() {
            MceTestState.percent = -1
            let indicator = createTemporaryObject(indicatorComponent, root)
            compare(indicator.visible, false)
            MceTestState.percent = 25
            compare(indicator.visible, true)
            compare(indicator.chargeValue, 1)
        }
    }
}
