import QtQuick
import QtTest
import org.nemomobile.lipstick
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
        name: "SwitcherCloseAll"
        when: windowShown

        function findButton(item, text) {
            for (let i = 0; i < item.children.length; i++) {
                const child = item.children[i]
                if (child.text === text && child.clicked !== undefined) {
                    return child
                }
                const found = findButton(child, text)
                if (found) {
                    return found
                }
            }
            return null
        }

        // More apps than the list of cards keeps as delegates
        function test_closeAllClosesEveryApp() {
            Lipstick.compositor.closed = []
            const switcher = createTemporaryObject(switcherComponent, root)
            for (let id = 1; id <= 12; id++) {
                switcher.switchModel.append({ "window": id, "icon": "" })
            }
            switcher.open()
            const button = findButton(switcher, "Close all")
            verify(button)
            waitForRendering(button)
            mouseClick(button)
            tryCompare(Lipstick.compositor.closed, "length", 12)
            compare(Lipstick.compositor.closed.slice().sort((a, b) => a - b), [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12])
        }
    }
}
