// SPDX-License-Identifier: BSD-3-Clause
import QtQuick
import QtTest
import Nemo
import Nemo.Configuration

Item {
    id: root
    width: 360
    height: 720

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

    TestCase {
        name: "DesktopSettings"
        when: windowShown

        function init() {
            ConfigurationStore.values = {}
        }

        // The last roller opens below the bottom of a small screen: the page scrolls to show it all
        function test_openLastRollerFits() {
            const component = Qt.createComponent(Qt.resolvedUrl("../../settings-plugins/desktop/desktop.qml"))
            compare(component.status, Component.Ready, component.errorString())
            const page = createTemporaryObject(component, root, { width: root.width, height: root.height })
            const roller = findItem(page, (child) => child.label === "Shade on lock screen")
            verify(roller)
            const flickable = findItem(page, (child) => child.contentY !== undefined)
            verify(flickable, "the page has no Flickable")

            roller.activated = true
            // The roller opens in 150 ms
            wait(300)
            flickable.contentY = Math.max(0, flickable.contentHeight - flickable.height)
            const bottom = roller.mapToItem(page, 0, roller.height).y
            verify(bottom <= page.height, "the open roller ends at " + bottom + ", below " + page.height)
        }
    }
}
