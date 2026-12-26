import QtQuick
import QtTest
import "../../src/qml/widgets"

Item {
    id: root
    width: 360
    height: 720

    Component {
        id: areaComponent
        WidgetArea {
            width: 300
            spacing: 10
            path: testWidgetsPath
        }
    }

    TestCase {
        name: "WidgetArea"
        when: windowShown

        function loaders(area) {
            const result = []
            for (let i = 0; i < area.children.length; i++) {
                const child = area.children[i]
                if (child.widgetId !== undefined) {
                    result.push(child)
                }
            }
            return result
        }

        function loader(area, widgetId) {
            return loaders(area).find(item => item.widgetId === widgetId)
        }

        function waitForLoaders(area) {
            tryVerify(() => loaders(area).every(item => item.status === Loader.Ready || item.status === Loader.Error))
        }

        function test_lockscreen_widgets() {
            const area = createTemporaryObject(areaComponent, root, { place: "lockscreen" })
            // Broken widget.json, no Widget.qml and feed only widgets are left out
            compare(area.count, 3)
            compare(loaders(area).map(item => item.widgetId), ["broken", "dummy", "secret"])
        }

        function test_feed_widgets() {
            const area = createTemporaryObject(areaComponent, root, { place: "feed" })
            compare(loaders(area).map(item => item.widgetId), ["broken", "dummy", "feedonly", "secret"])
        }

        function test_broken_widget_keeps_the_others() {
            const area = createTemporaryObject(areaComponent, root, { place: "lockscreen" })
            waitForLoaders(area)

            const broken = loader(area, "broken")
            compare(broken.status, Loader.Error)
            compare(broken.visible, false)
            compare(broken.height, 0)

            const dummy = loader(area, "dummy")
            compare(dummy.status, Loader.Ready)
            compare(dummy.item.objectName, "dummyWidget")
            compare(dummy.item.width, 300)
            compare(dummy.item.place, "lockscreen")
            compare(loader(area, "secret").status, Loader.Ready)

            // The broken widget takes no space in the column
            tryCompare(area, "height", 40 + 10 + 30)
        }

        function test_order_and_limit() {
            const area = createTemporaryObject(areaComponent, root, {
                place: "lockscreen",
                order: ["secret", "unknown", "dummy", "feedonly"],
                limit: 2
            })
            compare(loaders(area).map(item => item.widgetId), ["secret", "dummy"])

            area.order = []
            compare(area.count, 0)

            area.order = undefined
            area.limit = 0
            compare(area.count, 3)
        }

        function test_private_data_summary() {
            const area = createTemporaryObject(areaComponent, root, {
                place: "lockscreen",
                showPrivateData: false
            })
            waitForLoaders(area)
            compare(loader(area, "secret").item.text, "1 event today")
            compare(loader(area, "dummy").item.showDetails, true)

            area.showPrivateData = true
            compare(loader(area, "secret").item.text, "Meeting with the bank at 10:00")
        }
    }
}
