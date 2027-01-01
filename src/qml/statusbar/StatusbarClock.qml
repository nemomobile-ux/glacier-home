// SPDX-License-Identifier: BSD-3-Clause
import QtQuick
import Nemo
import Nemo.Time

// Changes at the start of each minute and when the system time changes
Item {
    property alias fontPixelSize: hours.font.pixelSize
    width: hours.width

    WallClock {
        id: wallClock
        enabled: true
        updateFrequency: WallClock.Minute
    }

    Text {
        id: hours
        objectName: "hours"
        wrapMode: Text.WrapAnywhere
        color: Theme.textColor
        height: parent.height
        verticalAlignment: Text.AlignVCenter

        text: {
            //Todo: Get regional settings
            var separator = ":"
            return Qt.formatDateTime(wallClock.time, "hh") + separator + Qt.formatDateTime(wallClock.time, "mm")
        }
    }
}
