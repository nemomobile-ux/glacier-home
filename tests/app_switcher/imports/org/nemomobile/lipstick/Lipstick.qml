pragma Singleton
import QtQuick

QtObject {
    property QtObject compositor: QtObject {
        // Window ids given to windowToFront()
        property var raised: []
        // Window ids given to closeClientForWindowId()
        property var closed: []
        // Size of the window of every app
        property size windowSize: Qt.size(1280, 744)
        signal displayOff()
        function windowForId(windowId) {
            return {
                "width": windowSize.width,
                "height": windowSize.height,
                "contentOrientation": Qt.PrimaryOrientation,
                "title": "App " + windowId
            }
        }
        function windowToFront(windowId) { raised.push(windowId) }
        function closeClientForWindowId(windowId) { closed.push(windowId) }
    }
}
