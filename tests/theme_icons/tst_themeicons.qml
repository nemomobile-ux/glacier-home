// SPDX-FileCopyrightText: 2026 Nemo Mobile contributors
// SPDX-License-Identifier: BSD-3-Clause

import QtQuick
import QtTest
import Nemo

import "../../src/qml/dialogs"

// Theme icons are white files: the power key dialog asks for them in the text color, so they show in a light theme
Item {
    id: desktop
    width: 360
    height: 720

    // Replaces the MCE connection of the compositor
    QtObject {
        id: mceConnect
        property bool rebootDialogVisible: true
        signal powerKeyPressed()
    }

    RebootDialog {
        id: rebootDialog
    }

    TestCase {
        name: "ThemeIcons"
        when: windowShown

        // The Image child that shows the theme icon of the given name, with or without a color after "?"
        function themeImage(item, name) {
            for (const child of item.children) {
                if (child.source !== undefined && child.source.toString().startsWith("image://theme/" + name)) {
                    return child
                }
                const image = themeImage(child, name)
                if (image) {
                    return image
                }
            }
            return null
        }

        function test_rebootDialogIcons_data() {
            return [
                {tag: "power off", name: "power-off"},
                {tag: "reboot", name: "refresh"}
            ]
        }

        function test_rebootDialogIcons(data) {
            compare(themeImage(rebootDialog, data.name).source.toString(),
                    "image://theme/" + data.name + "?" + Theme.textColor)
        }
    }
}
