import QtQuick

// All LocationSettings objects share one value, as they read the same location.conf
QtObject {
    id: settings

    property bool locationEnabled: false
    property Connections store: Connections {
        target: LocationStore
        function onEnabledChanged() {
            settings.locationEnabled = LocationStore.enabled
        }
    }

    onLocationEnabledChanged: LocationStore.enabled = locationEnabled
    Component.onCompleted: locationEnabled = LocationStore.enabled
}
