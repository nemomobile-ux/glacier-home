pragma Singleton
import QtQuick

// Stand-in for the compositor of lipstick: NotificationItem listens to the display signals, NotificationPreview takes
// the size of the window
QtObject {
    property QtObject compositor: QtObject {
        signal displayOn
        signal displayOff
        property QtObject quickWindow: QtObject {
            property int width: 720
            property int height: 1280
        }
    }
}
