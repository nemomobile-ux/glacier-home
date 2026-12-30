import QtQuick
import QtTest
import Nemo

import "../../src/qml/lockscreen"

// The keypad of the device lock
Item {
    id: root
    width: 720
    height: 1440

    DeviceLockUI {
        id: deviceLock
    }

    // The background of the first digit button
    function findButtonBackground(item) {
        for (let i = 0; i < item.children.length; i++) {
            const child = item.children[i]
            if (child.parent.isAction === false && child.border !== undefined) {
                return child
            }
            const found = findButtonBackground(child)
            if (found) {
                return found
            }
        }
        return null
    }

    TestCase {
        name: "DeviceLockUI"
        when: windowShown

        // The border of a digit button is the text color, only transparent
        function test_buttonBorderColor() {
            const background = findButtonBackground(deviceLock)
            verify(background)
            const border = background.border.color
            verify(Qt.colorEqual(Qt.alpha(border, 1), Theme.textColor))
            fuzzyCompare(border.a, 0.1, 0.01)
        }
    }
}
