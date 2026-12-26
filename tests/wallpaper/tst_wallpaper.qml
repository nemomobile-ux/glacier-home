import QtQuick
import QtQuick.Controls
import QtTest

// Run without the gallery stub: the image picker cannot load, like on a device without glacier-gallery
Item {
    id: root
    width: 720
    height: 1440

    // wallpaper.qml pushes the picker on the page stack of the window that created it
    StackView {
        id: pageStack
        anchors.fill: parent
    }

    TestCase {
        name: "Wallpaper"
        when: windowShown

        function findLabel(item, text) {
            if (item.text === text) {
                return item
            }
            for (var i = 0; i < item.children.length; i++) {
                var found = findLabel(item.children[i], text)
                if (found) {
                    return found
                }
            }
            return null
        }

        function test_differentImagesSwitch() {
            var component = Qt.createComponent(Qt.resolvedUrl("../../settings-plugins/wallpaper/wallpaper.qml"))
            compare(component.status, Component.Ready, component.errorString())
            var page = createTemporaryObject(component, root, {width: root.width, height: root.height})
            var check = findLabel(page, "Use different images for lockscreen and home screen")
            var lockScreen = findLabel(page, "Lockscreen wallpaper")
            verify(check)
            verify(lockScreen)
            verify(check.checked)
            verify(lockScreen.visible)
            waitForRendering(check)
            mouseClick(check)
            verify(!check.checked)
            verify(!lockScreen.visible)
        }

        function test_missingGalleryIsExplained() {
            var component = Qt.createComponent(Qt.resolvedUrl("../../settings-plugins/wallpaper/wallpaper.qml"))
            compare(component.status, Component.Ready, component.errorString())
            var page = createTemporaryObject(component, root, {width: root.width, height: root.height})
            var error = findLabel(page, "Pictures cannot be shown: the image picker needs the Gallery app "
                                        + "(glacier-gallery).")
            verify(error)
            compare(error.visible, false)

            ignoreWarning(/Cannot open the image picker:.*/)
            page.openImagePicker("/home/glacier/homeScreen/wallpaperImage")
            compare(error.visible, true)
            compare(pageStack.depth, 0)
        }
    }
}
