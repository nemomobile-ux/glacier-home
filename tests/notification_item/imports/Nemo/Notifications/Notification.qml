import QtQuick

// The real library blocks at the exit of the test runner without a session bus
QtObject {
    property string appName
    property string summary
    property string previewSummary
    property string body
    property int itemCount
    property real progress
    property bool isTransient
    function publish() { }
    function close() { }
}
