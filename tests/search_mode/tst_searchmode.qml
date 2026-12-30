import QtQuick
import QtTest
import Nemo
import Nemo.Configuration
import "../../src/qml"

Item {
    id: root
    width: 360
    height: 720

    readonly property string alwaysKey: "/home/glacier/appLauncher/alwaysShowSearch"
    readonly property string onPullKey: "/home/glacier/appLauncher/showSearchOnPull"

    // Replace the objects of the home screen that the launcher uses
    Item {
        id: desktop
        width: root.width
        height: root.height
    }

    QtObject {
        id: fileUtils
        function getBlacklistedApplications() { return [] }
    }

    QtObject {
        id: pkgUtils
        signal packageManagerTransactionStarted()
        signal packageManagerActionProgress(string action, string status, int progress)
        signal packageManagerTransactionFinished()
    }

    Item {
        id: lockScreen
    }

    // The settings page is not on a page stack here
    property Item pageStack: null
    QtObject {
        id: applicationWindow
        property QtObject pageStack: QtObject {
            property int depth: 1
        }
    }

    Component {
        id: launcherComponent
        AppLauncher {}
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
        name: "SearchMode"
        when: windowShown

        function init() {
            ConfigurationStore.values = {}
        }

        function createSettingsPage() {
            const component = Qt.createComponent(Qt.resolvedUrl("../../settings-plugins/desktop/desktop.qml"))
            compare(component.status, Component.Ready, component.errorString())
            return createTemporaryObject(component, root)
        }

        function findRoller(page) {
            return findItem(page, (child) => child.itemHeight !== undefined && child.activated !== undefined)
        }

        // Pulls the app grid down and tells if the search panel came
        function pullShowsSearch() {
            const launcher = createTemporaryObject(launcherComponent, root)
            const searchPanel = findItem(launcher, (child) => child.searchField !== undefined)
            const grid = findItem(launcher, (child) => child.cellWidth !== undefined)
            verify(searchPanel)
            verify(grid)
            grid.contentY = -Theme.itemHeightHuge - 10
            return searchPanel.visible
        }

        function test_settingsShowStoredValues_data() {
            return [
                { tag: "nothing stored", values: {}, index: 0 },
                { tag: "always", values: { [alwaysKey]: true }, index: 0 },
                { tag: "on pull, before the third state", values: { [alwaysKey]: false }, index: 1 },
                { tag: "on pull", values: { [alwaysKey]: false, [onPullKey]: true }, index: 1 },
                { tag: "never", values: { [alwaysKey]: false, [onPullKey]: false }, index: 2 }
            ]
        }

        function test_settingsShowStoredValues(data) {
            ConfigurationStore.values = data.values
            const roller = findRoller(createSettingsPage())
            verify(roller)
            compare(roller.model.count, 3)
            compare(roller.currentIndex, data.index)
        }

        function test_settingsStoreChoice_data() {
            return [
                { tag: "always", index: 0, always: true, onPull: true },
                { tag: "on pull", index: 1, always: false, onPull: true },
                { tag: "never", index: 2, always: false, onPull: false }
            ]
        }

        function test_settingsStoreChoice(data) {
            // Start from another state, so that the click changes it
            ConfigurationStore.values = data.index === 1 ? { [alwaysKey]: true } : { [alwaysKey]: false }
            // The roller gesture is tested in qtquickcontrols-nemo; here the chosen index is stored
            const roller = findRoller(createSettingsPage())
            verify(roller)
            roller.currentIndex = data.index
            // Both keys default to true, the stub does not store a default value
            compare(ConfigurationStore.values[alwaysKey] ?? true, data.always)
            compare(ConfigurationStore.values[onPullKey] ?? true, data.onPull)
        }

        function test_switchStoresValue_data() {
            return [
                { tag: "windowed mode", text: "Enable windowed mode", key: "/home/glacier/windowedMode", value: true },
                { tag: "infinite pager", text: "Infinite scrolling main screen",
                    key: "/home/glacier/homeScreen/infinityPager", value: true },
                { tag: "window animation", text: "Window animation",
                    key: "/home/glacier/homeScreen/windowAnimation", value: false }
            ]
        }

        function test_switchStoresValue(data) {
            const page = createSettingsPage()
            page.width = root.width
            const check = findItem(page, (child) => child.text === data.text && child.checked !== undefined)
            verify(check)
            compare(check.width, check.parent.width)
            waitForRendering(check)
            mouseClick(check)
            compare(check.checked, data.value)
            compare(ConfigurationStore.values[data.key], data.value)
        }

        function test_pullShowsSearch() {
            ConfigurationStore.values = { [alwaysKey]: false }
            compare(pullShowsSearch(), true)
        }

        // After a search the panel is small again, and the app grid gets its height back
        function test_gridAfterSearch() {
            ConfigurationStore.values = { [alwaysKey]: true }
            const launcher = createTemporaryObject(launcherComponent, root,
                                                   { "width": root.width, "height": root.height })
            const searchPanel = findItem(launcher, (child) => child.searchField !== undefined)
            // The item around the grid: its height is what is left beside the search panel
            const gridArea = findItem(launcher, (child) => child.cellWidth !== undefined).parent
            const gridHeight = gridArea.height
            const panelHeight = searchPanel.height
            verify(gridHeight > 0)
            searchPanel.searchField.forceActiveFocus()
            searchPanel.searchField.text = "cal"
            compare(searchPanel.searchActive, true)
            // The results take the whole launcher
            compare(searchPanel.y, 0)
            compare(searchPanel.height, launcher.height)
            searchPanel.cleanup()
            compare(searchPanel.searchActive, false)
            compare(searchPanel.height, panelHeight)
            compare(gridArea.height, gridHeight)
        }

        function test_pullNever() {
            ConfigurationStore.values = { [alwaysKey]: false, [onPullKey]: false }
            compare(pullShowsSearch(), false)
        }
    }
}
