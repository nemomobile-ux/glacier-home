import QtQuick

// Stand-in without dconf: keeps the value in memory
QtObject {
    property string key
    property var value: defaultValue
    property var defaultValue
}
