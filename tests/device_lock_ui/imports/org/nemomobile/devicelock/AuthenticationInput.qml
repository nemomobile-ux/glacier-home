import QtQuick

// Stand-in for the device lock input: the feedback values and signals DeviceLockUI uses
QtObject {
    enum Feedback { EnterSecurityCode, IncorrectSecurityCode, TemporarilyLocked }

    property int maximumAttempts: -1

    signal feedback(int feedback, var data)
    signal authenticationEnded(bool confirmed)

    function enterSecurityCode(code) {
    }
}
