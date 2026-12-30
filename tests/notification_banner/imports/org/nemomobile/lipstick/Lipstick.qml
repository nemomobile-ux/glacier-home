pragma Singleton
import QtQuick

// Stand-in for the compositor of lipstick: the size of its window and the orientation of the screen
QtObject {
    property QtObject compositor: QtObject {
        property int screenOrientation: Qt.PrimaryOrientation
        property QtObject quickWindow: QtObject {
            property real width: 1280
            property real height: 800
        }
    }
}
