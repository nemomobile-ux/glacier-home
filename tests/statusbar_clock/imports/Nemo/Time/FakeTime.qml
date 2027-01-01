// SPDX-License-Identifier: BSD-3-Clause
pragma Singleton
import QtQuick

// The time of every fake WallClock, set by the test
QtObject {
    property date now: new Date(2026, 11, 18, 9, 5, 40)
}
