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

    TestCase {
        name: "PagerWrap"
        when: windowShown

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
    }
}
