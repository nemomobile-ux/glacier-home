import QtQuick

QtObject {
    property string key
    property var defaultValue
    property var value: key in ConfigurationStore.values ? ConfigurationStore.values[key] : defaultValue
}
