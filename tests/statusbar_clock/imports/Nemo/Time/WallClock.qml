// SPDX-License-Identifier: BSD-3-Clause
import QtQuick

// WallClock of nemo-qml-plugin-time with the time of FakeTime
QtObject {
    enum UpdateFrequency { Day, Hour, Minute, Second }

    property bool enabled: true
    property int updateFrequency: WallClock.Second
    readonly property date time: FakeTime.now
}
