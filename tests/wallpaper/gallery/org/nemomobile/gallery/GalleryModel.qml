import QtQuick

// Stand-in for the Tracker model of glacier-gallery; the test sets the state
ListModel {
    property bool loading: true
    property bool error: false

    function createFilter(parentItem, name, filterType, keyToFilter, value) { return null }
}
