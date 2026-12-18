import QtQuick
import QtTest
import "../../src/qml/lockscreen"

// Runs with LANG=cs_CZ.UTF-8 (CMakeLists.txt)
Item {
    width: 400
    height: 400

    // Replaces the wall clock of lipstick
    QtObject {
        id: wallClock
        property date time: new Date(2026, 11, 18, 9, 5)
    }

    LockscreenClock {
        id: clock
    }

    TestCase {
        name: "LockscreenClock"
        when: windowShown

        // Qt.formatDateTime() wrote English names in every language
        function test_dateInTheLanguageOfTheUser() {
            compare(Qt.locale().name, "cs_CZ")
            const date = findChild(clock, "dateDisplay")
            verify(date.text.indexOf("pá") >= 0, date.text)
            verify(date.text.indexOf("Fri") < 0, date.text)
        }
    }
}
