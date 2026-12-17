import QtQuick
import QtTest
import "../../src/qml/applauncher"

// LaunchWatcher with a fake LauncherItem, a fake compositor and a fake window model
Item {
    id: root

    QtObject {
        id: fakeApp
        property bool isLaunching: false
        property string title: "Calculator"
        property string exec: "/usr/bin/glacier-calc --some-option %U"
        property string fileID: "org.example.calculator.desktop"
    }

    QtObject {
        id: fakeCompositor
        signal windowAdded(QtObject window)
        signal windowRaised(QtObject window)
    }

    // The rules are in GlacierWindowModel, tested in glacier_window_model
    QtObject {
        id: fakeWindowModel
        function belongsTo(window, app) {
            return window.appId === "glacier-calc"
        }
    }

    Component {
        id: windowComponent
        QtObject {
            property string title
            property string appId
        }
    }

    LaunchWatcher {
        id: watcher
        app: fakeApp
        compositor: fakeCompositor
        windowModel: fakeWindowModel
        failureTimeout: 200
    }

    SignalSpy {
        id: failedSpy
        target: watcher
        signalName: "launchFailed"
    }

    TestCase {
        name: "LaunchWatcher"

        function init() {
            fakeApp.isLaunching = false
            watcher.failureTimer.stop()
            failedSpy.clear()
        }

        function window(title, appId) {
            return createTemporaryObject(windowComponent, root, { title: title, appId: appId })
        }

        function test_windowEndsLaunch_data() {
            return [
                { tag: "same title", title: "Calculator", appId: "" },
                { tag: "window of the app", title: "Calc", appId: "glacier-calc" }
            ]
        }

        function test_windowEndsLaunch(data) {
            fakeApp.isLaunching = true
            fakeCompositor.windowAdded(window(data.title, data.appId))
            compare(fakeApp.isLaunching, false)
            compare(failedSpy.count, 0)
        }

        function test_raisedWindowEndsLaunch() {
            fakeApp.isLaunching = true
            fakeCompositor.windowRaised(window("Calculator", ""))
            compare(fakeApp.isLaunching, false)
            compare(failedSpy.count, 0)
        }

        function test_otherWindowKeepsLaunching() {
            fakeApp.isLaunching = true
            fakeCompositor.windowAdded(window("Clock", "org.example.clock"))
            compare(fakeApp.isLaunching, true)
            compare(failedSpy.count, 0)
        }

        // Lipstick ends isLaunching after its timeout
        function test_noWindowFails() {
            fakeApp.isLaunching = true
            fakeCompositor.windowAdded(window("Clock", "org.example.clock"))
            fakeApp.isLaunching = false
            compare(failedSpy.count, 0)
            tryCompare(failedSpy, "count", 1)
        }

        function test_windowAfterLipstickTimeout() {
            fakeApp.isLaunching = true
            fakeApp.isLaunching = false
            fakeCompositor.windowAdded(window("Calculator", ""))
            wait(watcher.failureTimeout * 2)
            compare(failedSpy.count, 0)
        }

        function test_nextLaunchStartsAgain() {
            fakeApp.isLaunching = true
            fakeCompositor.windowAdded(window("Calculator", ""))
            fakeApp.isLaunching = true
            fakeApp.isLaunching = false
            tryCompare(failedSpy, "count", 1)
        }

        function test_windowWhileNotLaunching() {
            fakeCompositor.windowAdded(window("Calculator", ""))
            compare(fakeApp.isLaunching, false)
            compare(failedSpy.count, 0)
        }
    }
}
