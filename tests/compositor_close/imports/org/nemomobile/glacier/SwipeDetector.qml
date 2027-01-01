// SPDX-License-Identifier: BSD-3-Clause
pragma Singleton
import QtQuick

// Stand-in for the gesture detector of glacier-home: no gestures in this test
QtObject {
    enum Edge { Top, Bottom, Left, Right }
    enum Direction { Up, Down, LeftDir, RightDir }

    property bool enabled: true
    property bool active: false
    property real deltaX: 0
    property real deltaY: 0
    property bool edgeGesture: false
    property int edge: 0
    property int orientation: 0
    property real edgeSize: 0

    signal deltaChanged
    signal edgeSwipeDetected(int edge)
    signal swipeDetected(int direction)
    signal threeFingerSwipeDetected
}
