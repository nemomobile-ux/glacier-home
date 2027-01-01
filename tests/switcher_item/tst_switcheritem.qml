import QtQuick
import QtTest
import Nemo
import org.nemomobile.lipstick
import "../../src/qml/appswitcher"

// The thumbnail of a window in the switcher. A window of the panel's shape whose app turned its content
// (contentOrientation) is turned back and keeps the shape it was drawn in; it fits into the cell without stretching,
// with room above and below it for the icon and the close button, which stick out of its edges by half their height.
Item {
    id: root
    width: 400
    height: 400

    // Used by SwitcherItem
    QtObject {
        id: switcherRoot
        property bool closeMode: false
    }

    Component {
        id: windowComponent
        Item {
            property int contentOrientation: Qt.PrimaryOrientation
        }
    }

    Component {
        id: cellComponent
        Repeater {
            property alias cellModel: cellModel
            model: ListModel {
                id: cellModel
                ListElement { window: 1 }
            }
            SwitcherItem {}
        }
    }

    TestCase {
        name: "SwitcherItem"
        when: windowShown

        // The orientation turned by 90 degrees against the panel, whatever the test screen is
        function turnedOrientation() {
            return Screen.primaryOrientation === Qt.PortraitOrientation ? Qt.LandscapeOrientation
                                                                       : Qt.PortraitOrientation
        }

        // The thumbnail item, at any depth below the cell
        function findPixmap(item) {
            for (let i = 0; i < item.children.length; i++) {
                const child = item.children[i]
                if (child.windowId === 1)
                    return child
                const inner = findPixmap(child)
                if (inner)
                    return inner
            }
            return null
        }

        // The rectangle that the thumbnail covers in the cell; its content must be upright
        function shownRect(cell, orientation) {
            const pixmap = findPixmap(cell)
            verify(pixmap)
            const contentAngle = Screen.angleBetween(orientation, Screen.primaryOrientation)
            compare((pixmap.rotation + contentAngle + 360) % 360, 0, "content turned")
            let a = pixmap.mapToItem(cell, 0, 0)
            let b = pixmap.mapToItem(cell, pixmap.width, pixmap.height)
            return Qt.rect(Math.round(Math.min(a.x, b.x)), Math.round(Math.min(a.y, b.y)),
                           Math.round(Math.abs(b.x - a.x)), Math.round(Math.abs(b.y - a.y)))
        }

        // The rectangle of a shownWidth x shownHeight card that fits into the cell with half a button above and below
        function fitRect(shownWidth, shownHeight, cellWidth, cellHeight) {
            const button = Theme.iconSizeLauncher * 2
            const scale = Math.min(cellWidth / shownWidth, cellHeight / (shownHeight + button))
            return Qt.rect((cellWidth - shownWidth * scale) / 2, (cellHeight - shownHeight * scale) / 2,
                           shownWidth * scale, shownHeight * scale)
        }

        // One pixel of slack: shownRect rounds, and anchors.centerIn puts the card on a whole pixel
        function compareRect(actual, expected) {
            fuzzyCompare(actual.x, expected.x, 1, "x")
            fuzzyCompare(actual.y, expected.y, 1, "y")
            fuzzyCompare(actual.width, expected.width, 1, "width")
            fuzzyCompare(actual.height, expected.height, 1, "height")
        }

        function thumbnail(windowWidth, windowHeight, orientation, cellWidth, cellHeight) {
            let window = createTemporaryObject(windowComponent, root, { width: windowWidth, height: windowHeight,
                                                                        contentOrientation: orientation })
            Lipstick.windows = { 1: window }
            let repeater = createTemporaryObject(cellComponent, root)
            let cell = repeater.itemAt(0)
            cell.width = cellWidth
            cell.height = cellHeight
            return shownRect(cell, orientation)
        }

        function test_upright() {
            compareRect(thumbnail(200, 400, Qt.PrimaryOrientation, 150, 300), fitRect(200, 400, 150, 300))
            compareRect(thumbnail(200, 400, Screen.primaryOrientation, 150, 300), fitRect(200, 400, 150, 300))
        }

        // Landscape home, the app drew landscape into the portrait buffer
        function test_turnedInTurnedCell() {
            compareRect(thumbnail(200, 400, turnedOrientation(), 300, 150), fitRect(400, 200, 300, 150))
        }

        // Portrait home, the app still shows the landscape it drew last
        function test_turnedInUprightCell() {
            compare(thumbnail(200, 400, turnedOrientation(), 160, 300), Qt.rect(0, 110, 160, 80))
        }

        // The centre of the first item below the cell for which test() is true
        function centerOf(cell, test) {
            const found = []
            const walk = (item) => {
                for (let i = 0; i < item.children.length; i++) {
                    if (test(item.children[i]))
                        found.push(item.children[i])
                    walk(item.children[i])
                }
            }
            walk(cell)
            verify(found.length > 0)
            const p = found[0].mapToItem(cell, found[0].width / 2, found[0].height / 2)
            return Qt.point(Math.round(p.x), Math.round(p.y))
        }

        // The icon sits on the top edge of the shown card and the close button on its bottom edge, also when the
        // thumbnail is turned (on a phone locked to landscape they were on its sides, cut off by the cell)
        function test_buttonsOnTopAndBottom_data() {
            return [
                { tag: "upright", orientation: Qt.PrimaryOrientation, shown: [200, 400], cell: [150, 300] },
                { tag: "turned", orientation: -1, shown: [400, 200], cell: [300, 150] }
            ]
        }

        function test_buttonsOnTopAndBottom(data) {
            const orientation = data.orientation === -1 ? turnedOrientation() : data.orientation
            let window = createTemporaryObject(windowComponent, root, { width: 200, height: 400,
                                                                        contentOrientation: orientation })
            Lipstick.windows = { 1: window }
            let repeater = createTemporaryObject(cellComponent, root)
            let cell = repeater.itemAt(0)
            cell.width = data.cell[0]
            cell.height = data.cell[1]
            const rect = fitRect(data.shown[0], data.shown[1], data.cell[0], data.cell[1])
            compareRect(shownRect(cell, orientation), rect)
            const centerX = rect.x + rect.width / 2
            const close = centerOf(cell, (child) => String(child).indexOf("CloseButton") === 0)
            fuzzyCompare(close.x, centerX, 1, "close button x")
            fuzzyCompare(close.y, rect.y + rect.height, 1, "close button y")
            const icon = centerOf(cell, (child) => child.fillMode !== undefined && child.windowId === undefined
                                                  && String(child.source).length > 0)
            fuzzyCompare(icon.x, centerX, 1, "icon x")
            fuzzyCompare(icon.y, rect.y, 1, "icon y")
        }

        // A window that the compositor rotates has a buffer of the landscape shape
        function test_landscapeBufferInUprightCell() {
            compare(thumbnail(400, 200, Qt.PrimaryOrientation, 160, 300), Qt.rect(0, 110, 160, 80))
        }

        // The first item below the cell for which test() is true
        function find(item, test) {
            for (let i = 0; i < item.children.length; i++) {
                const child = item.children[i]
                if (test(child))
                    return child
                const inner = find(child, test)
                if (inner)
                    return inner
            }
            return null
        }

        // The rectangle of item in the cell, after the scale and the turn of its parents
        function rectIn(cell, item) {
            verify(item)
            const a = item.mapToItem(cell, 0, 0)
            const b = item.mapToItem(cell, item.width, item.height)
            return Qt.rect(Math.min(a.x, b.x), Math.min(a.y, b.y), Math.abs(b.x - a.x), Math.abs(b.y - a.y))
        }

        // One pixel of slack: anchors.centerIn puts the card on a whole pixel
        function verifyInside(cell, rect, what) {
            verify(rect.width > 0 && rect.height > 0, what + " has a size")
            verify(rect.x >= -1 && rect.y >= -1, what + " starts inside the cell: " + rect)
            verify(rect.x + rect.width <= cell.width + 1, what + " ends inside the cell width: " + rect)
            verify(rect.y + rect.height <= cell.height + 1, what + " ends inside the cell height: " + rect)
        }

        // The cell clips: the card, the icon and the close button must fit into it. A portrait window in a portrait
        // cell (a 1280x800 panel locked to portrait) took the cell's full height, and both buttons were cut in half.
        function test_buttonsInsideCell_data() {
            return [
                { tag: "portrait window, portrait cell", window: [744, 1280], orientation: 0, cell: [588, 921] },
                { tag: "landscape window, landscape cell", window: [1280, 744], orientation: 0, cell: [600, 300] },
                { tag: "landscape window, portrait cell", window: [1280, 744], orientation: 0, cell: [588, 441] },
                { tag: "portrait window, landscape cell", window: [744, 1280], orientation: 0, cell: [600, 300] },
                { tag: "turned window, portrait cell", window: [1280, 744], orientation: -1, cell: [588, 921] },
                { tag: "turned window, landscape cell", window: [744, 1280], orientation: -1, cell: [600, 300] }
            ]
        }

        function test_buttonsInsideCell(data) {
            const orientation = data.orientation === -1 ? turnedOrientation() : Qt.PrimaryOrientation
            const window = createTemporaryObject(windowComponent, root, { width: data.window[0],
                                                                          height: data.window[1],
                                                                          contentOrientation: orientation })
            Lipstick.windows = { 1: window }
            const repeater = createTemporaryObject(cellComponent, root)
            const cell = repeater.itemAt(0)
            cell.width = data.cell[0]
            cell.height = data.cell[1]

            const card = findPixmap(cell)
            const close = find(cell, (child) => String(child).indexOf("CloseButton") === 0)
            const icon = find(cell, (child) => child.fillMode !== undefined && child.windowId === undefined)
            verifyInside(cell, rectIn(cell, card), "card")
            verifyInside(cell, rectIn(cell, close), "close button")
            verifyInside(cell, rectIn(cell, icon), "icon")
        }
    }
}
