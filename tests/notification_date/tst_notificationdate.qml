import QtQuick
import QtTest

import "../../src/qml/feedspage"

// The date of the notification pages is as large as the clock of the status bar
Item {
    // The status bar and the clock of the home screen
    Item {
        id: statusbar
        property real clockFontSize: 28
    }

    QtObject {
        id: wallClock
        property date time: new Date(2026, 11, 30, 9, 9)
    }

    DateLabel {
        id: date
    }

    TestCase {
        name: "NotificationDate"

        function test_clockSize() {
            compare(date.font.pixelSize, 28)
            statusbar.clockFontSize = 20
            compare(date.font.pixelSize, 20)
        }

        function test_dayAndMonth() {
            verify(date.text.indexOf("30") >= 0)
            verify(date.text.indexOf(Qt.locale().dayName(3)) >= 0)
        }
    }
}
