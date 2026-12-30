// SPDX-License-Identifier: BSD-3-Clause
import QtQuick

// Fake of the libconnman-qt model with the properties the quick settings use. The deprecated TechnologyModel is
// left out on purpose: it writes a warning into the journal each time it is created.
ListModel {
    property string name
    property bool powered
    property bool connected
    property bool available: true

    signal technologiesChanged()

    function setPowered(value) {
        powered = value
    }
}
