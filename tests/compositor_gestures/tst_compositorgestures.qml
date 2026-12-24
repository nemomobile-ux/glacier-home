import QtQuick
import QtTest
import Nemo.Configuration
import org.nemomobile.lipstick
import "../../src/qml"

// Edge swipes over an app window in GlacierCompositor on a 400x800 panel, with a stub compositor and stub windows.
Item {
    id: root
    width: 400
    height: 800

    // Takes the touch from the gesture area once it moved far enough, as an item that steals the grab
    DragHandler {
        id: grabTaker
        enabled: false
        target: null
        dragThreshold: 300
        grabPermissions: PointerHandler.CanTakeOverFromAnything
    }

    Component {
        id: compositorComponent
        GlacierCompositor {
        }
    }

    // A Wayland window as lipstick gives it to QML. resize() asks the client; the client keeps its size here.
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
            property size requestedSize

            width: 400
            height: 800

            function resize(size) {
                requestedSize = size
            }

            function takeFocus() {
            }
        }
    }

    TestCase {
        name: "CompositorGestures"
        when: windowShown

        property Item compositor
        property Item app

        function start(windowedMode) {
            ConfigurationStore.values = { "/home/glacier/windowedMode": windowedMode }
            compositor = createTemporaryObject(compositorComponent, root)
            const comp = Lipstick.compositor
            const home = createTemporaryObject(windowComponent, root,
                                               { title: "Home", isInProcess: true, windowId: 1 })
            app = createTemporaryObject(windowComponent, root, { windowId: 2 })
            comp.windows = [home, app]
            comp.windowAdded(home)
            comp.windowAdded(app)
            compare(comp.topmostWindow, app.userData)
        }

        function cleanup() {
            grabTaker.enabled = false
            ConfigurationStore.values = {}
        }

        // The touch is taken away during the swipe: the gesture area gets no release
        function test_canceledSwipe() {
            start(false)
            const comp = Lipstick.compositor
            grabTaker.enabled = true
            mousePress(compositor, 200, 795)
            mouseMove(compositor, 200, 600)
            verify(app.userData.opacity < 1)
            verify(compositor.applicationLayer.y < 0)

            mouseMove(compositor, 200, 400)
            verify(grabTaker.active)
            mouseRelease(compositor, 200, 400)

            tryCompare(app.userData, "opacity", 1)
            tryCompare(compositor.applicationLayer, "y", 0)
            compare(comp.gestureOnGoing, false)
            compare(comp.topmostWindow, app.userData)
            compare(comp.closedWindowIds.length, 0)
        }

        // The usual close swipe still closes the app and fades it out
        function test_closeSwipe() {
            start(false)
            const comp = Lipstick.compositor
            mousePress(compositor, 200, 795)
            mouseMove(compositor, 200, 600)
            mouseMove(compositor, 200, 400)
            mouseRelease(compositor, 200, 400)

            compare(comp.closedWindowIds, [2])
            tryCompare(comp, "homeActive", true)
            tryCompare(app.userData, "opacity", 1)
            compare(comp.gestureOnGoing, false)
        }
    }
}
