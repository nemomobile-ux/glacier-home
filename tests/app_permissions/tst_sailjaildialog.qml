// SPDX-License-Identifier: BSD-3-Clause
import QtQuick
import QtTest
import "../../src/qml/dialogs"

// The launch prompt of sailjail offers "Run without sandbox" for an app without a sandbox profile of its own
Item {
    id: root
    width: 720
    height: 1440

    // SailjailPromptAgent of glacier-home
    QtObject {
        id: sailjailPromptAgent
        property var activePrompt: null
        signal promptRequested(string appName, string appIcon, var permissionNames, var permissionDescriptions,
                               string desktopFile)
    }

    Component {
        id: promptComponent
        QtObject {
            property string result
            function accept() { result = "accepted" }
            function deny() { result = "denied" }
            function dismiss() { result = "dismissed" }
        }
    }

    // A LauncherItem and the allItems model of the launcher
    Component {
        id: appComponent
        QtObject {
            property string filePath
            property bool sandboxingDisabled: false
            property int launched: 0
            function launchApplication() { launched++ }
        }
    }

    Component {
        id: dialogComponent
        SailjailPermissionDialog {
            anchors.fill: parent
        }
    }

    function findItem(item, test) {
        for (let i = 0; i < item.children.length; i++) {
            const child = item.children[i]
            if (test(child)) {
                return child
            }
            const found = findItem(child, test)
            if (found) {
                return found
            }
        }
        return null
    }

    TestCase {
        name: "SailjailDialog"
        when: windowShown

        function showPrompt(desktopFile) {
            const app = createTemporaryObject(appComponent, root, { "filePath": desktopFile })
            const dialog = createTemporaryObject(dialogComponent, root, {
                "launcherModel": { "allItems": { "itemCount": 1, "get": function(index) { return app } } }
            })
            sailjailPromptAgent.activePrompt = createTemporaryObject(promptComponent, root)
            sailjailPromptAgent.promptRequested("App", "", ["Audio", "Internet"], ["", ""], desktopFile)
            // lipstick binds it to the lock screen too
            dialog.visible = true
            waitForRendering(dialog)
            return { "dialog": dialog, "app": app, "prompt": sailjailPromptAgent.activePrompt }
        }

        function runButton(dialog) {
            return findItem(dialog, (child) => child.text === "Run without sandbox")
        }

        function test_normalAppKeepsPrompt() {
            const shown = showPrompt("/usr/share/applications/harbour-sailhn.desktop")
            verify(!runButton(shown.dialog).visible)
        }

        function test_runWithoutSandbox() {
            const shown = showPrompt("/usr/share/applications/foot.desktop")
            const button = runButton(shown.dialog)
            verify(button.visible)
            mouseClick(button)
            verify(shown.app.sandboxingDisabled)
            // No decision stored in sailjaild: the sandbox can be turned on again later
            compare(shown.prompt.result, "dismissed")
            compare(shown.app.launched, 1)
        }
    }
}
