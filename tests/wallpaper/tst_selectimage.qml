import QtQuick
import QtQuick.Controls
import QtTest

// Run with the gallery stub in the import path
Item {
    id: root
    width: 720
    height: 1440

    StackView {
        id: pageStack
        anchors.fill: parent
    }

    TestCase {
        name: "SelectImage"
        when: windowShown

        // The model of the GalleryView
        function findGallery(item) {
            if (item.model && item.model.hasOwnProperty("loading")) {
                return item.model
            }
            for (var i = 0; i < item.children.length; i++) {
                var found = findGallery(item.children[i])
                if (found) {
                    return found
                }
            }
            return null
        }

        function findLabel(item, start) {
            if (typeof item.text === "string" && item.text.indexOf(start) === 0) {
                return item
            }
            for (var i = 0; i < item.children.length; i++) {
                var found = findLabel(item.children[i], start)
                if (found) {
                    return found
                }
            }
            return null
        }

        function test_emptyOrBrokenGalleryIsExplained() {
            var component = Qt.createComponent(Qt.resolvedUrl("../../settings-plugins/wallpaper/selectImage.qml"))
            compare(component.status, Component.Ready, component.errorString())
            var page = createTemporaryObject(component, root, {width: root.width, height: root.height})
            var gallery = findGallery(page)
            verify(gallery)

            // While Tracker answers, the spinner of the view is enough
            verify(!findLabel(page, "No pictures found").visible)

            gallery.loading = false
            verify(findLabel(page, "No pictures found").visible)

            gallery.error = true
            verify(findLabel(page, "The list of pictures cannot be read.").visible)

            gallery.error = false
            gallery.append({url: "file:///tmp/picture.png"})
            verify(!findLabel(page, "No pictures found").visible)
        }
    }
}
