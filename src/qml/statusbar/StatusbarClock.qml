// SPDX-License-Identifier: BSD-3-Clause
import QtQuick
import Nemo
import Nemo.Controls

// The time in the status bar, in the theme font size, so that it follows the display scale
Item {
    id: root

    property var time: new Date()
    property real barHeight: height
    property alias font: hours.font

    width: hours.width

    Text {
        id: hours
        height: root.height
        font.pixelSize: Math.min(Theme.fontSizeSmall, root.barHeight)
        color: Theme.textColor
        verticalAlignment: Text.AlignVCenter
        text: Qt.formatDateTime(root.time, "hh:mm")
    }
}
