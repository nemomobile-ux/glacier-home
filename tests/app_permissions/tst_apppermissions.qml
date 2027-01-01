// SPDX-License-Identifier: BSD-3-Clause
import QtQuick
import QtTest
import "../../src/qml/applauncher"

// The permissions page of the launcher menu shows the sailjail state of an app and changes it
Item {
    id: root
    width: 720
    height: 1440

    Item {
        id: statusbar
        height: 50
    }

    Component {
        id: pageComponent
        AppPermissionsPage {
            width: root.width
            height: root.height
        }
    }

    // A LauncherItem of lipstick
    Component {
        id: appComponent
        QtObject {
            property string title: "SailHN"
            property string iconId: "harbour-sailhn"
            property string filePath: "/usr/share/applications/harbour-sailhn.desktop"
            property bool isSandboxed: true
            property bool sandboxingDisabled: false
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
        name: "AppPermissions"
        when: windowShown

        // harbour-sailhn asks for Internet, Secrets and WebView; the user allowed the start and Internet and WebView
        function createPage(allowed, filePath) {
            const app = createTemporaryObject(appComponent, root)
            if (filePath) {
                app.filePath = filePath
            }
            const page = createTemporaryObject(pageComponent, root, { "launcherItem": app })
            page.permissions.requested = ["Internet", "Secrets", "WebView", "Harbour.Custom"]
            page.permissions.granted = ["Internet", "WebView"]
            page.permissions.launchAllowed = allowed === undefined ? 1 : allowed
            // The Column places the rows when the window draws
            waitForRendering(page)
            return page
        }

        function row(page, text) {
            return findItem(page, (child) => child.text === text && child.checked !== undefined && child.visible)
        }

        function label(page, text) {
            return findItem(page, (child) => child.text === text && child.checked === undefined)
        }

        function test_asksSailjaildByDesktopName() {
            const page = createPage()
            compare(page.permissions.application, "harbour-sailhn")
        }

        function test_showsPermissions() {
            const page = createPage()
            verify(row(page, "Internet").checked)
            verify(!row(page, "Secrets").checked)
            // Readable names; an unknown permission keeps its name
            verify(row(page, "Web content").checked)
            verify(row(page, "Harbour.Custom") !== null)
            verify(row(page, "Allowed to start").checked)
            verify(!label(page, "Not decided yet: the app asks on its next start").visible)
        }

        function test_switchGrantsAndRevokes() {
            const page = createPage()
            mouseClick(row(page, "Secrets"))
            compare(page.permissions.granted, ["Internet", "WebView", "Secrets"])
            verify(row(page, "Secrets").checked)
            waitForRendering(page)
            mouseClick(row(page, "Internet"))
            compare(page.permissions.granted, ["WebView", "Secrets"])
            verify(!row(page, "Internet").checked)
        }

        // Without the group privileged sailjaild keeps its state: the switch shows it and the page says why
        function test_refusedChangeKeepsState() {
            const page = createPage()
            page.permissions.denyChanges = true
            mouseClick(row(page, "Secrets"))
            compare(page.permissions.granted, ["Internet", "WebView"])
            verify(!row(page, "Secrets").checked)
            verify(label(page, "Only an administrator can change the permissions of apps").visible)
        }

        function test_deniedAppHasNoPermissions() {
            const page = createPage(2)
            verify(!row(page, "Allowed to start").checked)
            verify(!row(page, "Internet").enabled)
            mouseClick(row(page, "Allowed to start"))
            compare(page.permissions.launchAllowed, 1)
            waitForRendering(page)
            verify(row(page, "Internet").enabled)
        }

        function test_askAgain() {
            const page = createPage()
            const button = findItem(page, (child) => child.text === "Ask again")
            verify(button.enabled)
            mouseClick(button)
            compare(page.permissions.launchAllowed, 0)
            verify(label(page, "Not decided yet: the app asks on its next start").visible)
            verify(!button.enabled)
        }

        function test_noPermissions() {
            const page = createPage()
            page.permissions.requested = []
            verify(label(page, "The app asks for no permissions").visible)
        }

        function test_normalAppHasNoSandboxSwitch() {
            const page = createPage()
            compare(page.permissions.mode, "Normal")
            compare(row(page, "Sandbox"), null)
        }

        // foot has no [X-Sailjail] section: the default profile sandboxes it unless the user takes it out
        function test_sandboxSwitch() {
            const page = createPage(1, "/usr/share/applications/foot.desktop")
            compare(page.permissions.mode, "Compatibility")
            verify(row(page, "Sandbox").checked)
            verify(row(page, "Internet").visible)
            mouseClick(row(page, "Sandbox"))
            verify(page.launcherItem.sandboxingDisabled)
            verify(!row(page, "Sandbox").checked)
            compare(row(page, "Internet"), null)
            verify(label(page, "The app starts without a sandbox. It can read and change all your files and settings.")
                   .visible)
            waitForRendering(page)
            mouseClick(row(page, "Sandbox"))
            verify(!page.launcherItem.sandboxingDisabled)
            verify(row(page, "Internet").visible)
        }

        // "Ask again" also puts the app back into the sandbox: the prompt offers the choice again
        function test_askAgainResetsSandbox() {
            const page = createPage(1, "/usr/share/applications/foot.desktop")
            mouseClick(row(page, "Sandbox"))
            waitForRendering(page)
            mouseClick(findItem(page, (child) => child.text === "Ask again"))
            verify(!page.launcherItem.sandboxingDisabled)
            compare(page.permissions.launchAllowed, 0)
            verify(row(page, "Sandbox").checked)
        }

        function test_close() {
            const page = createPage()
            const spy = createTemporaryObject(signalSpyComponent, root, { "target": page, "signalName": "closed" })
            mouseClick(findItem(page, (child) => child.text === "Close"))
            compare(spy.count, 1)
        }
    }

    Component {
        id: signalSpyComponent
        SignalSpy {}
    }
}
