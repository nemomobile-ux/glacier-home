pragma Singleton
import QtQuick

QtObject {
    property QtObject compositor: QtObject {
        // Window ids given to closeClientForWindowId()
        property var closed: []
        signal displayOff()
        function windowForId(windowId) {
            return { "width": 1280, "height": 744, "contentOrientation": Qt.PrimaryOrientation, "title": "App" }
        }
        function windowToFront(windowId) { }
        function closeClientForWindowId(windowId) { closed.push(windowId) }
    }
}
