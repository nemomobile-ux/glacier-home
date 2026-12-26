pragma Singleton
import QtQuick

QtObject {
    property QtObject compositor: QtObject {
        function setClickCoordinate(position) {}
        function windowToFront(windowId) {}
    }
}
