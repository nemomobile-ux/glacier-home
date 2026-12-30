import QtQuick
import QtTest
import org.nemomobile.lipstick
import "../../src/qml"

Item {
    id: root
    width: 1280
    height: 800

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
        name: "AppSwitcher"
        when: windowShown

        function findCard(item) {
            for (let i = 0; i < item.children.length; i++) {
                const child = item.children[i]
                if (child.windowId !== undefined) {
                    return child
                }
                const found = findCard(child)
                if (found) {
                    return found
                }
            }
            return null
        }

        // Opens the switcher with one app; its window has the size given
        function openSwitcher(windowSize) {
            Lipstick.compositor.raised = []
            Lipstick.compositor.windowSize = windowSize
            const switcher = createTemporaryObject(switcherComponent, root)
            switcher.switchModel.append({ "window": 1, "icon": "" })
            switcher.open()
            tryVerify(() => findCard(switcher) !== null)
            const card = findCard(switcher)
            waitForRendering(card)
            return { "switcher": switcher, "card": card }
        }

        function test_tapOnCard() {
            const shown = openSwitcher(Qt.size(1280, 744))
            mouseClick(shown.card, shown.card.width / 2, shown.card.height / 2)
            compare(Lipstick.compositor.raised, [1])
            compare(shown.switcher.opened, false)
        }

        // The window preview is scaled to fit its slot in the list: the free space around it is background. The app
        // icon and the close button sit in the middle of the top and the bottom edge, so the taps go beside them.
        function test_tapBesideCard_data() {
            return [
                { tag: "below a landscape window", size: Qt.size(1280, 744), dx: -0.8, dy: 1 },
                { tag: "above a landscape window", size: Qt.size(1280, 744), dx: -0.8, dy: -1 },
                { tag: "right of a portrait window", size: Qt.size(400, 1000), dx: 1, dy: 0 }
            ]
        }

        function test_tapBesideCard(data) {
            const shown = openSwitcher(data.size)
            const card = shown.card
            const scale = card.scale
            const centre = card.mapToItem(root, card.width / 2, card.height / 2)
            const x = centre.x + data.dx * card.width * scale / 2 + Math.sign(data.dx) * (data.dy === 0 ? 20 : 0)
            const y = centre.y + data.dy * (card.height * scale / 2 + 20)
            mouseClick(root, x, y)
            compare(Lipstick.compositor.raised, [])
            compare(shown.switcher.opened, false)
        }
    }
}
