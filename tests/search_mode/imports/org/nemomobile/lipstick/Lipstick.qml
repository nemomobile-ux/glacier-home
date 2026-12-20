pragma Singleton
import QtQuick

QtObject {
    property QtObject compositor: QtObject {
        signal displayOff()
        signal windowAdded(var window)
        signal windowRaised(var window)
        function isInputMethodWindow(window) { return false }
    }
}
