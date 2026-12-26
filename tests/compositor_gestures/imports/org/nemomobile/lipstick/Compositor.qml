import QtQuick

// The parts of LipstickCompositor that GlacierCompositor uses. The test adds windows with windowAdded().
QtObject {
    id: compositor

    property bool homeActive
    property int topmostWindowId
    property int sensorOrientation: Qt.PrimaryOrientation
    property string orientationLock: "dynamic"
    property int screenOrientation: Qt.PrimaryOrientation
    property QtObject quickWindow: null
    property var windows: []
    property var closedWindowIds: []

    signal displayOff()
    signal windowAdded(var window)
    signal windowRaised(var window)
    signal windowRemoved(var window)

    function windowForId(windowId) {
        for (let i = 0; i < windows.length; i++) {
            if (windows[i].windowId === windowId)
                return windows[i]
        }
        return null
    }

    function closeClientForWindowId(windowId) {
        closedWindowIds = closedWindowIds.concat([windowId])
    }

    function clearKeyboardFocus() {
    }

    function setDisplayOff() {
    }

    Component.onCompleted: Lipstick.compositor = compositor
}
