import QtQuick
import QtQml.Models
import QtTest
import "../../src/qml/mainscreen"

Item {
    id: root
    width: 400
    height: 600

    Component {
        id: pathPager
        Pager {
            property real travel: 0
            property real lastOffset: 0
            width: 400
            height: 600
            // Distance on the circle of three pages, the wrap from 3 to 0 is no movement
            onOffsetChanged: {
                let step = Math.abs(offset - lastOffset)
                travel += Math.min(step, count - step)
                lastOffset = offset
            }
            model: ObjectModel {
                Rectangle { width: 400; height: 600; color: "red" }
                Flickable { width: 400; height: 600; contentHeight: 1200
                    Rectangle { width: 400; height: 1200; color: "green" } }
                Rectangle { width: 400; height: 600; color: "blue" }
            }
        }
    }

    // Like the switcher page: a horizontal list of cards, the one in the middle is the current one. As with a few
    // apps open, the cards together are narrower than the list.
    Component {
        id: listPager
        Pager {
            width: 400
            height: 600
            property alias cards: cardsList
            model: ObjectModel {
                Rectangle { width: 400; height: 600; color: "red" }
                Rectangle { width: 400; height: 600; color: "green" }
                Item {
                    width: 400
                    height: 600
                    ListView {
                        id: cardsList
                        y: 200
                        width: 400
                        height: 200
                        orientation: ListView.Horizontal
                        snapMode: ListView.SnapToItem
                        highlightRangeMode: ListView.StrictlyEnforceRange
                        preferredHighlightBegin: 140
                        preferredHighlightEnd: 260
                        boundsBehavior: Flickable.StopAtBounds
                        model: 3
                        // A card follows the finger up to be closed, as in SwitcherItem
                        delegate: Rectangle {
                            width: 120
                            height: 200
                            color: index % 2 ? "gray" : "white"
                            MouseArea {
                                anchors.fill: parent
                                onPositionChanged: function(mouse) {}
                            }
                        }
                    }
                }
            }
        }
    }

    // Pages kept outside the pager, as the home screen had them until a pager made again left them undrawn
    ObjectModel {
        id: sharedPages
        Rectangle { width: 400; height: 600; color: "red" }
        Rectangle { width: 400; height: 600; color: "green" }
        Rectangle { width: 400; height: 600; color: "blue" }
    }

    Component {
        id: sharedPagesPager
        Pager {
            width: 400
            height: 600
            model: sharedPages
            currentIndex: 1
        }
    }

    // As on the home screen: each pager makes its own pages
    Component {
        id: ownPagesPager
        Pager {
            width: 400
            height: 600
            currentIndex: 1
            model: ObjectModel {
                Rectangle { width: 400; height: 600; color: "red" }
                Rectangle { width: 400; height: 600; color: "green" }
                Rectangle { width: 400; height: 600; color: "blue" }
            }
        }
    }

    // Like an icon of the launcher, which is moved after a long press
    Component {
        id: iconComponent
        MouseArea {
            property Item pagerItem
            x: 150
            y: 350
            width: 100
            height: 100
            onPressAndHold: {
                drag.target = this
                pagerItem.interactive = false
            }
            onReleased: pagerItem.interactive = true
        }
    }

    TestCase {
        name: "PagerWrap"
        when: windowShown

        function swipeAt(view, y, dir) {
            let start = dir < 0 ? 300 : 100
            let t = touchEvent(view)
            t.press(0, view, start, y).commit()
            for (let i = 1; i <= 20; i++) {
                wait(10)
                t.move(0, view, start + dir * i * 10, y).commit()
            }
            t.release(0, view, start + dir * 200, y).commit()
            wait(1000)
        }

        // A swipe over the cards scrolls them; at the last card, or beside the cards, the page turns
        function test_nestedList() {
            let view = createTemporaryObject(listPager, root, { currentIndex: 2 })
            view.cards.currentIndex = 0
            wait(400)
            swipeAt(view, 300, -1)
            compare(view.currentIndex, 2)
            verify(view.cards.currentIndex > 0, "the cards scroll")
            view.cards.currentIndex = 2
            wait(400)
            swipeAt(view, 300, -1)
            compare(view.currentIndex, 0, "at the last card the page turns")
            view.currentIndex = 2
            view.cards.currentIndex = 1
            wait(400)
            swipeAt(view, 500, 1)
            compare(view.currentIndex, 1, "beside the cards the page turns")
            compare(view.cards.currentIndex, 1)
        }

        // The switcher's list has no current item (-1): its ends are found by the card in the middle. After the
        // swipe, the pager rests on a page, not between two
        function test_nestedListWithoutCurrentItem() {
            let view = createTemporaryObject(listPager, root, { currentIndex: 2 })
            view.cards.currentIndex = 2
            wait(400)
            view.cards.currentIndex = -1
            swipeAt(view, 300, -1)
            compare(view.currentIndex, 0, "at the last card the page turns")
            compare(view.offset % 1, 0, "the pager rests on a page")
            view.currentIndex = 2
            view.cards.currentIndex = 0
            wait(400)
            view.cards.currentIndex = -1
            swipeAt(view, 300, -1)
            compare(view.currentIndex, 2, "the cards scroll, the page stays")
            compare(view.offset % 1, 0, "the pager rests on a page")
        }

        function test_swipe_travel_data() {
            return [
                { tag: "feeds left", from: 0, dir: -1, to: 1 },
                { tag: "feeds right", from: 0, dir: 1, to: 2 },
                { tag: "launcher left", from: 1, dir: -1, to: 2 },
                { tag: "launcher right", from: 1, dir: 1, to: 0 },
                { tag: "switcher left", from: 2, dir: -1, to: 0 },
                { tag: "switcher right", from: 2, dir: 1, to: 1 },
            ]
        }
        function test_swipe_travel(data) {
            let view = createTemporaryObject(pathPager, root, { currentIndex: data.from })
            wait(400)
            compare(view.currentIndex, data.from)
            view.travel = 0
            view.lastOffset = view.offset
            let start = data.dir < 0 ? 300 : 100
            let t = touchEvent(view)
            t.press(0, view, start, 400).commit()
            for (let i = 1; i <= 20; i++) {
                wait(10)
                t.move(0, view, start + data.dir * i * 10, 400).commit()
            }
            t.release(0, view, start + data.dir * 200, 400).commit()
            wait(1000)
            compare(view.currentIndex, data.to)
            verify(view.travel < 1.1, "pages travelled: " + view.travel)
        }

        // The home screen in landscape: the pager is turned inside the portrait screen
        function test_turned_data() {
            return [
                { tag: "90 left", angle: 90, dx: -1, dy: 0, to: 2 },
                { tag: "90 right", angle: 90, dx: 1, dy: 0, to: 0 },
                { tag: "270 left", angle: 270, dx: -1, dy: 0, to: 2 },
                { tag: "270 right", angle: 270, dx: 1, dy: 0, to: 0 },
                { tag: "90 up", angle: 90, dx: 0, dy: -1, to: 1 },
                { tag: "270 down", angle: 270, dx: 0, dy: 1, to: 1 },
            ]
        }
        function test_turned(data) {
            let view = createTemporaryObject(pathPager, root,
                                             { currentIndex: 1, turned: true, rotation: data.angle,
                                               width: 600, height: 400, x: -100, y: 100 })
            wait(400)
            let t = touchEvent(view)
            t.press(0, view, 300, 200).commit()
            for (let i = 1; i <= 15; i++) {
                wait(10)
                t.move(0, view, 300 + data.dx * i * 10, 200 + data.dy * i * 10).commit()
            }
            t.release(0, view, 300 + data.dx * 150, 200 + data.dy * 150).commit()
            wait(1000)
            compare(view.currentIndex, data.to)
        }

        function swipe(view, from, to, steps, delay) {
            let t = touchEvent(view)
            t.press(0, view, from, 400).commit()
            for (let i = 1; i <= steps; i++) {
                wait(delay)
                t.move(0, view, from + (to - from) * i / steps, 400).commit()
            }
            t.release(0, view, to, 400).commit()
        }

        // The second swipe starts while the page of the first one still moves
        function test_quickSwipes_data() {
            return [
                { tag: "two left", dir: -1, count: 2, to: 2 },
                { tag: "two right", dir: 1, count: 2, to: 1 },
                { tag: "three left", dir: -1, count: 3, to: 0 },
                { tag: "four right", dir: 1, count: 4, to: 2 },
            ]
        }
        function test_quickSwipes(data) {
            let view = createTemporaryObject(pathPager, root, { currentIndex: 0 })
            wait(400)
            for (let i = 0; i < data.count; i++) {
                swipe(view, 200 - data.dir * 60, 200 + data.dir * 60, 6, 8)
                wait(30)
            }
            wait(1000)
            compare(view.currentIndex, data.to)
        }

        // A flick shorter than a sixth of the width
        function test_shortFlick_data() {
            return [
                { tag: "left", dir: -1, to: 2 },
                { tag: "right", dir: 1, to: 0 },
            ]
        }
        function test_shortFlick(data) {
            let view = createTemporaryObject(pathPager, root, { currentIndex: 1 })
            wait(400)
            swipe(view, 200, 200 + data.dir * 50, 5, 8)
            wait(1000)
            compare(view.currentIndex, data.to)
        }

        // The same way, but slow: the user looks at the next page and does not want it
        function test_shortSlowDragStays() {
            let view = createTemporaryObject(pathPager, root, { currentIndex: 1 })
            wait(400)
            swipe(view, 200, 150, 10, 40)
            wait(1000)
            compare(view.currentIndex, 1)
        }

        // Far to the left, then quickly back: the user changed the decision
        function test_turnedBackStays() {
            let view = createTemporaryObject(pathPager, root, { currentIndex: 1 })
            wait(400)
            let t = touchEvent(view)
            t.press(0, view, 300, 400).commit()
            for (let x = 290; x >= 100; x -= 10) {
                wait(8)
                t.move(0, view, x, 400).commit()
            }
            for (let x = 110; x <= 200; x += 10) {
                wait(8)
                t.move(0, view, x, 400).commit()
            }
            t.release(0, view, 200, 400).commit()
            wait(1000)
            compare(view.currentIndex, 1)
        }

        // A finger that rests before the release is no flick
        function test_restingFinger() {
            let view = createTemporaryObject(pathPager, root, { currentIndex: 1 })
            wait(400)
            let t = touchEvent(view)
            t.press(0, view, 200, 400).commit()
            for (let x = 190; x >= 150; x -= 10) {
                wait(8)
                t.move(0, view, x, 400).commit()
            }
            wait(300)
            t.release(0, view, 150, 400).commit()
            wait(1000)
            compare(view.currentIndex, 1)
        }

        function test_iconDragKeepsPage() {
            let view = createTemporaryObject(pathPager, root, { currentIndex: 1 })
            let icon = createTemporaryObject(iconComponent, view.currentItem.contentItem, { pagerItem: view })
            wait(400)
            view.travel = 0
            view.lastOffset = view.offset
            let t = touchEvent(view)
            t.press(0, view, 200, 400).commit()
            tryCompare(view, "interactive", false, 2000)
            for (let x = 195; x >= 50; x -= 5) {
                wait(8)
                t.move(0, view, x, 400).commit()
            }
            verify(icon.x < 50, "icon x: " + icon.x)
            t.release(0, view, 50, 400).commit()
            wait(500)
            compare(view.currentIndex, 1)
            verify(view.travel < 0.01, "pages travelled: " + view.travel)

            // The next swipe works again
            swipe(view, 350, 100, 10, 8)
            wait(500)
            compare(view.currentIndex, 2)
        }

        // The setting of the infinite pager destroys the pager and makes it again
        function test_madeAgainDrawsPage_data() {
            return [
                { tag: "own pages", pager: ownPagesPager },
                { tag: "shared pages", pager: sharedPagesPager }
            ]
        }

        function test_madeAgainDrawsPage(data) {
            let first = createTemporaryObject(data.pager, root)
            waitForRendering(first)
            first.destroy()
            wait(100)
            let view = createTemporaryObject(data.pager, root)
            waitForRendering(view)
            compare(view.currentItem.x, 0)
            // Qt 6.12: a PathView keeps the pages it takes from an earlier PathView culled until they move
            if (data.pager === sharedPagesPager) {
                expectFail("", "QQuickPathView::initItem culls a page that keeps the path position of the last view")
            }
            verify(Qt.colorEqual(grabImage(root).pixel(200, 300), "green"), "the current page is drawn")
        }
    }
}
