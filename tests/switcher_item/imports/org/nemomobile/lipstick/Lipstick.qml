pragma Singleton
import QtQuick

// windowForId() gives the window that the test puts into windows
QtObject {
    id: lipstick
    property var windows: ({})
    property QtObject compositor: QtObject {
        function windowForId(id) { return lipstick.windows[id] ? lipstick.windows[id] : null }
        function windowToFront(id) { }
        function closeClientForWindowId(id) { }
    }
}
