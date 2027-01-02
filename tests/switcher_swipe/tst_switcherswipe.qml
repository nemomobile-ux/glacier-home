import QtQuick
import QtQml.Models
import QtTest
import org.nemomobile.lipstick
import "../../src/qml"
import "../../src/qml/mainscreen"

// Touch gestures on the cards of the switcher: left and right scroll the cards, up closes the app, a tap opens it.
// The switcher is tested on its own (new UI) and as a page of the pager of the infinite scrolling.
Item {
    id: root
    width: 720
    height: 1440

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

    // As MainScreen with infinite scrolling: the switcher is the last page of a PathView
    Component {
        id: pagerComponent
        Pager {
            property alias switcher: pageSwitcher
            width: root.width
            height: root.height
            currentIndex: 2
            model: ObjectModel {
                Rectangle { width: root.width; height: root.height; color: "red" }
                Rectangle { width: root.width; height: root.height; color: "green" }
                Item {
                    width: root.width
                    height: root.height
                    AppSwitcher {
                        id: pageSwitcher
                        anchors.fill: parent
                        page: true
                    }
                }
            }
        }
    }

    TestCase {
        name: "SwitcherSwipe"
        when: windowShown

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

        // Every case once in each mode, with one app and with three apps (the card in the middle is shown)
        function withModes(rows) {
            const result = []
            for (const mode of [{ name: "new UI", pager: false }, { name: "infinite scrolling", pager: true }]) {
                for (const apps of [1, 3]) {
                    for (const row of rows) {
                        const data = Object.assign({}, row, { pager: mode.pager, apps: apps })
                        data.tag = mode.name + ", " + apps + " app" + (apps > 1 ? "s" : "")
                                + (row.tag ? ", " + row.tag : "")
                        result.push(data)
                    }
                }
            }
            return result
        }

        // Portrait windows, as on a phone
        function openSwitcher(data) {
            Lipstick.compositor.raised = []
            Lipstick.compositor.closed = []
            Lipstick.compositor.windowSize = Qt.size(720, 1440)
            let switcher = null
            let pager = null
            if (data.pager) {
                pager = createTemporaryObject(pagerComponent, root)
                switcher = pager.switcher
            } else {
                switcher = createTemporaryObject(switcherComponent, root)
            }
            for (let id = 1; id <= data.apps; id++) {
                switcher.switchModel.append({ "window": id, "icon": "" })
            }
            switcher.open()
            const list = findItem(switcher, (child) => child.orientation === ListView.Horizontal)
            verify(list)
            const index = data.apps > 1 ? 1 : 0
            list.positionViewAtIndex(index, ListView.Center)
            list.currentIndex = index
            tryVerify(() => list.currentItem !== null)
            const preview = findItem(list.currentItem, (child) => child.windowId === index + 1)
            verify(preview)
            const card = findItem(list.currentItem, (child) => child.dragOffsetY !== undefined)
            verify(card)
            waitForRendering(list)
            wait(300)
            return { "pager": pager, "list": list, "preview": preview, "card": card, "window": index + 1,
                     "index": index }
        }

        // The size of the card on the screen, after the scale
        function cardHeight(shown) {
            return shown.preview.height * shown.preview.scale
        }

        // The page of the pager did not turn
        function verifyPage(shown) {
            if (shown.pager) {
                tryCompare(shown.pager, "moving", false)
                compare(shown.pager.currentIndex, 2)
                compare(shown.pager.offset % 1, 0)
            }
        }

        // One finger from the card's centre by (dx, dy) in the given number of moves, waiting stepMs between them;
        // holdMs is the pause before the finger lifts. Returns the offset of the card after each move.
        function swipe(shown, dx, dy, steps, stepMs, holdMs) {
            const start = shown.preview.mapToItem(root, shown.preview.width / 2, shown.preview.height / 2)
            const offsets = []
            const touch = touchEvent(root)
            touch.press(0, root, start.x, start.y).commit()
            for (let i = 1; i <= steps; i++) {
                wait(stepMs)
                touch.move(0, root, start.x + dx * i / steps, start.y + dy * i / steps).commit()
                offsets.push(Math.round(shown.card.dragOffsetY))
            }
            wait(holdMs)
            touch.release(0, root, start.x + dx, start.y + dy).commit()
            wait(400)
            return offsets
        }

        // A short fast flick up closes the app: one tenth of the card in about 80 ms
        function test_fastFlickUpCloses_data() {
            return withModes([{}])
        }

        function test_fastFlickUpCloses(data) {
            const shown = openSwitcher(data)
            swipe(shown, 0, -cardHeight(shown) * 0.1, 5, 16, 0)
            tryCompare(Lipstick.compositor, "closed", [shown.window])
            compare(Lipstick.compositor.raised, [])
            verifyPage(shown)
        }

        // The same flick that stops before the finger lifts is not a close
        function test_flickThatStopsGoesBack_data() {
            return withModes([{}])
        }

        function test_flickThatStopsGoesBack(data) {
            const shown = openSwitcher(data)
            swipe(shown, 0, -cardHeight(shown) * 0.1, 5, 16, 300)
            wait(300)
            compare(Lipstick.compositor.closed, [])
        }

        // A slow drag past about 15% of the card closes it, also when the finger stops before it lifts
        function test_slowDragUpCloses_data() {
            return withModes([{}])
        }

        function test_slowDragUpCloses(data) {
            const shown = openSwitcher(data)
            swipe(shown, 0, -cardHeight(shown) * 0.2, 20, 30, 300)
            tryCompare(Lipstick.compositor, "closed", [shown.window])
            verifyPage(shown)
        }

        // The card follows the finger step by step. It moved by the finger's distance in its own, already moved
        // coordinates: every other step it jumped back (flicker), and it moved about half as far as the finger.
        function test_cardFollowsFinger_data() {
            return withModes([{ tag: "straight", dx: 0 }, { tag: "drift left", dx: -0.3 },
                              { tag: "drift right", dx: 0.3 }])
        }

        function test_cardFollowsFinger(data) {
            const shown = openSwitcher(data)
            const dy = -cardHeight(shown) * 0.12
            const offsets = swipe(shown, -dy * data.dx, dy, 12, 30, 300)
            for (let i = 1; i < offsets.length; i++) {
                verify(offsets[i] <= offsets[i - 1], "the card jumped back: " + offsets)
            }
            fuzzyCompare(offsets[offsets.length - 1], dy, 10, "the card is behind the finger: " + offsets)
            verifyPage(shown)
        }

        // A mostly vertical swipe with some drift to the side still closes the app, and the cards stay
        function test_diagonalSwipeUpCloses_data() {
            return withModes([
                { tag: "slow, drift left", dx: -0.35, steps: 20, stepMs: 30 },
                { tag: "slow, drift right", dx: 0.35, steps: 20, stepMs: 30 },
                { tag: "fast, drift left", dx: -0.35, steps: 6, stepMs: 16 }
            ])
        }

        function test_diagonalSwipeUpCloses(data) {
            const shown = openSwitcher(data)
            const dy = -cardHeight(shown) * 0.3
            swipe(shown, dy * -data.dx, dy, data.steps, data.stepMs, 0)
            tryCompare(Lipstick.compositor, "closed", [shown.window])
            compare(shown.list.currentIndex, shown.index)
            verifyPage(shown)
        }

        // A short slow drag up that stops is not a close: the card goes back
        function test_shortDragGoesBack_data() {
            return withModes([{}])
        }

        function test_shortDragGoesBack(data) {
            const shown = openSwitcher(data)
            swipe(shown, 0, -cardHeight(shown) * 0.06, 6, 30, 300)
            wait(300)
            compare(Lipstick.compositor.closed, [])
            compare(shown.card.dragOffsetY, 0)
        }

        // Left and right scroll the cards and close nothing, also with a little vertical drift
        function test_horizontalSwipeScrolls_data() {
            // Three apps: one app does not scroll
            return withModes([
                { tag: "left", dx: -300, dy: 0, index: 2 },
                { tag: "right", dx: 300, dy: 0, index: 0 },
                { tag: "left, drift up", dx: -300, dy: -60, index: 2 }
            ]).filter(row => row.apps === 3)
        }

        function test_horizontalSwipeScrolls(data) {
            const shown = openSwitcher(data)
            swipe(shown, data.dx, data.dy, 10, 16, 0)
            tryCompare(shown.list, "moving", false)
            compare(shown.list.currentIndex, data.index)
            compare(Lipstick.compositor.closed, [])
            compare(Lipstick.compositor.raised, [])
            verifyPage(shown)
        }

        // A tap opens the app
        function test_tapOpens_data() {
            return withModes([{}])
        }

        function test_tapOpens(data) {
            const shown = openSwitcher(data)
            const p = shown.preview.mapToItem(root, shown.preview.width / 2, shown.preview.height / 2)
            touchEvent(root).press(0, root, p.x, p.y).commit()
            wait(50)
            touchEvent(root).release(0, root, p.x, p.y).commit()
            tryCompare(Lipstick.compositor, "raised", [shown.window])
            compare(Lipstick.compositor.closed, [])
        }

        // A tap on the close button closes the app, also when the finger moves a little
        function test_tapCloseButton_data() {
            return withModes([{ tag: "still", dx: 0, dy: 0 }, { tag: "finger moves up", dx: 0, dy: -14 },
                              { tag: "finger moves sideways", dx: 14, dy: 0 }])
        }

        function test_tapCloseButton(data) {
            const shown = openSwitcher(data)
            const button = findItem(shown.list.currentItem, (child) => String(child).indexOf("CloseButton") === 0)
            verify(button)
            const p = button.mapToItem(root, button.width / 2, button.height / 4)
            const touch = touchEvent(root)
            touch.press(0, root, p.x, p.y).commit()
            wait(30)
            touch.move(0, root, p.x + data.dx, p.y + data.dy).commit()
            wait(30)
            touch.release(0, root, p.x + data.dx, p.y + data.dy).commit()
            tryCompare(Lipstick.compositor, "closed", [shown.window])
            compare(Lipstick.compositor.raised, [])
            verifyPage(shown)
        }
    }
}
