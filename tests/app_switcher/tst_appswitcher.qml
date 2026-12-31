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
            Lipstick.compositor.closed = []
            Lipstick.compositor.windowSize = windowSize
            const switcher = createTemporaryObject(switcherComponent, root)
            switcher.switchModel.append({ "window": 1, "icon": "" })
            switcher.open()
            tryVerify(() => findCard(switcher) !== null)
            const card = findCard(switcher)
            waitForRendering(card)
            return { "switcher": switcher, "card": card }
        }

        // The close button sits next to the preview, on the shown card (an Image with a clicked signal)
        function findCloseButton(card) {
            return findItem(card.parent, (child) => child.clicked !== undefined && child.source !== undefined)
        }

        function findItem(item, test) {
            for (let i = 0; i < item.children.length; i++) {
                const child = item.children[i]
                if (test(child)) {
                    return child
                }
                const found = findItem(child, test)
                if (found) {
                    return found
                }
            }
            return null
        }

        // The close button sits on the bottom edge of the card, half on the card and half below it. A finger moves a
        // little while it taps: on the upper half this was taken as the start of a drag and the app stayed.
        function test_tapCloseButton_data() {
            return [
                { tag: "upper half", y: 0.25, dx: 0 },
                { tag: "lower half", y: 0.75, dx: 0 },
                { tag: "upper half, finger moves", y: 0.25, dx: 12 },
                { tag: "lower half, finger moves", y: 0.75, dx: 12 }
            ]
        }

        function test_tapCloseButton(data) {
            const shown = openSwitcher(Qt.size(1280, 744))
            const button = findCloseButton(shown.card)
            verify(button)
            const p = button.mapToItem(root, button.width / 2, button.height * data.y)
            mousePress(root, p.x, p.y)
            mouseMove(root, p.x + data.dx / 2, p.y)
            mouseMove(root, p.x + data.dx, p.y)
            mouseRelease(root, p.x + data.dx, p.y)
            tryCompare(Lipstick.compositor, "closed", [1])
            compare(Lipstick.compositor.raised, [])
        }

        // The card moves up while it fades; it jumped to the end at once
        function test_closeButtonAnimates() {
            const shown = openSwitcher(Qt.size(1280, 744))
            const button = findCloseButton(shown.card)
            verify(button)
            let card = shown.card
            while (card && card.dragOffsetY === undefined) {
                card = card.parent
            }
            verify(card)
            const end = -card.height * 0.35
            mouseClick(button)
            verify(card.dragOffsetY > end + 1, "dragOffsetY " + card.dragOffsetY + ", end " + end)
            tryCompare(Lipstick.compositor, "closed", [1])
        }

        // A card swiped far up keeps its place while it fades; it slid back down to the close position before
        function test_swipeCloseDoesNotMoveBack() {
            const shown = openSwitcher(Qt.size(1280, 744))
            let card = shown.card
            while (card && card.dragOffsetY === undefined) {
                card = card.parent
            }
            verify(card)
            const area = shown.switcher
            const start = shown.card.mapToItem(area, shown.card.width / 2, shown.card.height / 2)
            mousePress(area, start.x, start.y)
            for (let step = 1; step <= 10; step++) {
                mouseMove(area, start.x, start.y - card.height * 0.08 * step)
            }
            const released = card.dragOffsetY
            verify(released < -card.height * 0.35 - 10, "dragOffsetY " + released + ", height " + card.height)
            mouseRelease(area, start.x, start.y - card.height * 0.8)
            wait(100)
            verify(card.dragOffsetY <= released + 1, "dragOffsetY " + card.dragOffsetY + ", released " + released)
            tryCompare(Lipstick.compositor, "closed", [1])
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
