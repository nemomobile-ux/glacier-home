// SPDX-License-Identifier: BSD-3-Clause
import QtQuick
import QtTest
import org.nemomobile.lipstick
import "../../src/qml"

// Which window GlacierCompositor shows when the topmost window closes: the one that was on top before it, as in
// GNOME Shell and phosh. A portal file chooser opened by an app gives the screen back to that app.
Item {
    id: root
    width: 400
    height: 800

    // MceConnect of glacier-home
    QtObject {
        id: mceConnect
        property bool rebootDialogVisible: false
        property bool callInProgress: false
    }

    Component {
        id: compositorComponent
        GlacierCompositor {
        }
    }

    // A Wayland window as lipstick gives it to QML
    Component {
        id: windowComponent
        Item {
            property string title: "app"
            property string category: ""
            property string appId: ""
            property bool isInProcess: false
            property int windowId
            property int contentRotation: 0
            property int contentOrientation: Qt.PrimaryOrientation
            property var userData

            width: 400
            height: 800

            function resize(size) {
            }

            function takeFocus() {
            }
        }
    }

    TestCase {
        name: "CompositorClose"
        when: windowShown

        property var comp

        function init() {
            LipstickSettings.lockscreenVisible = false
            createTemporaryObject(compositorComponent, root)
            comp = Lipstick.compositor
            const home = createTemporaryObject(windowComponent, root, { title: "Home", isInProcess: true, windowId: 1 })
            comp.windows = [home]
            comp.windowAdded(home)
        }

        function addWindow(appId, windowId) {
            const window = createTemporaryObject(windowComponent, root, { appId: appId, windowId: windowId })
            comp.windows = comp.windows.concat([window])
            comp.windowAdded(window)
            return window
        }

        function removeWindow(window) {
            comp.windows = comp.windows.filter(w => w !== window)
            comp.windowRemoved(window)
        }

        // On screen: the topmost window and the layer it is in
        function shows(window) {
            return comp.topmostWindow === window.userData && window.userData.visible && window.userData.parent.visible
        }

        // The app opened a portal dialog, a window of another client; the user closes it
        function test_dialogClosed() {
            const app = addWindow("glacier-browser", 2)
            const dialog = addWindow("xdg-desktop-portal-glacier", 3)
            verify(shows(dialog))
            removeWindow(dialog)
            verify(shows(app))
        }

        // An app started from the home screen goes back to the home screen
        function test_appFromHome() {
            const first = addWindow("glacier-browser", 2)
            comp.setCurrentWindow(comp.homeWindow)
            const second = addWindow("glacier-gallery", 3)
            removeWindow(second)
            compare(comp.topmostWindow, comp.homeWindow)
            verify(first.userData)
        }

        // The window that was below is gone already
        function test_previousClosedFirst() {
            const app = addWindow("glacier-browser", 2)
            const dialog = addWindow("xdg-desktop-portal-glacier", 3)
            removeWindow(app)
            removeWindow(dialog)
            compare(comp.topmostWindow, comp.homeWindow)
        }

        // A dialog opened from a dialog; the first one closes before the second
        function test_chain() {
            const app = addWindow("glacier-browser", 2)
            const first = addWindow("xdg-desktop-portal-glacier", 3)
            const second = addWindow("xdg-desktop-portal-glacier", 4)
            removeWindow(first)
            removeWindow(second)
            verify(shows(app))
        }

        // The lock screen does not change which window is below
        function test_dialogClosedAfterUnlock() {
            const app = addWindow("glacier-browser", 2)
            const dialog = addWindow("xdg-desktop-portal-glacier", 3)
            LipstickSettings.lockscreenVisible = true
            LipstickSettings.lockscreenVisible = false
            verify(shows(dialog))
            removeWindow(dialog)
            verify(shows(app))
        }

        // A window that is not on top closes: the topmost window stays
        function test_lowerWindowClosed() {
            const app = addWindow("glacier-browser", 2)
            const dialog = addWindow("xdg-desktop-portal-glacier", 3)
            removeWindow(app)
            verify(shows(dialog))
        }

        // The lock screen came up while the dialog was open: the app waits for the unlock
        function test_dialogClosedWhileLocked() {
            const app = addWindow("glacier-browser", 2)
            const dialog = addWindow("xdg-desktop-portal-glacier", 3)
            LipstickSettings.lockscreenVisible = true
            removeWindow(dialog)
            compare(comp.topmostWindow, comp.homeWindow)
            compare(comp.windowAfterUnlock, app.userData)
        }
    }
}
