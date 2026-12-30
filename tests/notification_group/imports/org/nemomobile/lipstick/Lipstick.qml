pragma Singleton
import QtQuick

// Stand-in for the compositor of lipstick: NotificationItem only listens to the display signals
QtObject {
    property QtObject compositor: QtObject {
        signal displayOn
        signal displayOff
    }
}
