pragma Singleton
import QtQuick

// An app is on top: the gestures are mapped to the parent item
QtObject {
    property QtObject compositor: QtObject {
        property bool homeActive: false
        property var topmostWindow: null
        property int screenOrientation: Qt.PrimaryOrientation
    }
}
