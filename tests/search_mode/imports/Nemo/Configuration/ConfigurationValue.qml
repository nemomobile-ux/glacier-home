import QtQuick

QtObject {
    property string key
    property var defaultValue
    property var value: ConfigurationStore.values[key] !== undefined ? ConfigurationStore.values[key] : defaultValue

    // Writes only what the code sets, not a default value read back
    onValueChanged: {
        if (ConfigurationStore.values[key] !== undefined || value !== defaultValue) {
            ConfigurationStore.write(key, value)
        }
    }
}
