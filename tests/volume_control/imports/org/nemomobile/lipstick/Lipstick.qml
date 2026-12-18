pragma Singleton
import QtQuick

QtObject {
    property var compositor: ({ quickWindow: { width: 360 } })
    property int screenshots: 0
    function takeScreenshot(path) {
        screenshots++
        return true
    }
}
