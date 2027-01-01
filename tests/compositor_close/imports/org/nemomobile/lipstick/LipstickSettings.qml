pragma Singleton
import QtQuick

QtObject {
    property bool lockscreenVisible: false

    function lockScreen(immediate) {
        lockscreenVisible = true
    }
}
