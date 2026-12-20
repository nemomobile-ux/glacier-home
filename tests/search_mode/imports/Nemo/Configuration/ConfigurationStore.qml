pragma Singleton
import QtQuick

// Replaces dconf: the values of all keys, shared by every ConfigurationValue
QtObject {
    property var values: ({})

    function write(key, value) {
        if (values[key] === value) {
            return
        }
        let copy = Object.assign({}, values)
        copy[key] = value
        values = copy
    }
}
