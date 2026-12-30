import QtQuick

// Running apps: "window" is the window id, as in the model of lipstick
ListModel {
    property int itemCount: count
    function windowId(index) { return get(index).window }
}
