import QtQuick

Item {
    property string place
    property bool showDetails: true
    readonly property alias text: label.text

    objectName: "secretWidget"
    implicitHeight: 30

    Text {
        id: label
        text: showDetails ? "Meeting with the bank at 10:00" : "1 event today"
    }
}
