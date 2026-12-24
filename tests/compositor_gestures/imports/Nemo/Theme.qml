pragma Singleton
import QtQuick

QtObject {
    property color accentColor: "blue"
    property color backgroundColor: "black"
    property int itemHeightMedium: 40
    property int itemHeightExtraLarge: 80

    function dp(value) { return value }
}
