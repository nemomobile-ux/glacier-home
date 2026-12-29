import QtQuick

// An empty launcher, enough for the grid to scroll
ListModel {
    property var blacklistedApplications: []
    // All apps, also the ones in folders: the apps are in allItems.apps
    property ListModel allItems: ListModel {
        property var apps: []
        property int itemCount: apps.length
        function get(index) { return apps[index] }
    }
}
