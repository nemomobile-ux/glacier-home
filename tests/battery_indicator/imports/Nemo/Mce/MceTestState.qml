pragma Singleton
import QtQuick

// What the test makes mce report; MCE sends -1 when there is no battery
QtObject {
    property bool valid: true
    property int percent: 80
}
