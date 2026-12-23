import QtQuick
import QtTest
import org.nemomobile.lipstick
import "../../src/qml/appswitcher"

// The thumbnail of a window in the switcher. A window of the panel's shape whose app turned its content
// (contentOrientation) is turned back and keeps the shape it was drawn in; it fits into the cell without stretching.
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
            compare(thumbnail(200, 400, Qt.PrimaryOrientation, 150, 300), Qt.rect(0, 0, 150, 300))
            compare(thumbnail(200, 400, Screen.primaryOrientation, 150, 300), Qt.rect(0, 0, 150, 300))
        }

        // Landscape home, the app drew landscape into the portrait buffer
        function test_turnedInTurnedCell() {
            compare(thumbnail(200, 400, turnedOrientation(), 300, 150), Qt.rect(0, 0, 300, 150))
        }

        // Portrait home, the app still shows the landscape it drew last
        function test_turnedInUprightCell() {
            compare(thumbnail(200, 400, turnedOrientation(), 160, 300), Qt.rect(0, 110, 160, 80))
        }

        // A window that the compositor rotates has a buffer of the landscape shape
        function test_landscapeBufferInUprightCell() {
            compare(thumbnail(400, 200, Qt.PrimaryOrientation, 160, 300), Qt.rect(0, 110, 160, 80))
        }
    }
}
