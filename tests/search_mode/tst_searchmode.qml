import QtQuick
import QtTest
import Nemo
import Nemo.Configuration
import org.nemomobile.glacier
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

    // The status bar of the home screen lies over the top of the launcher
    Item {
        id: statusbar
        width: root.width
        height: 40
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

    Component {
        id: appComponent
        QtObject {
            property string title
            property string filePath
            property bool isLaunching: false
            property int launchCount: 0
            function launchApplication() { launchCount++ }
        }
    }

    // No app runs
    QtObject {
        id: switcherStub
        property QtObject switchModel: QtObject {
            function windowIdForApp(app) { return 0 }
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

        // The result names the desktop file of the app; the app may be in a launcher folder, so it is not in the top
        // level of the drawer model
        function test_tapResultStartsApp() {
            const launcher = createTemporaryObject(launcherComponent, root)
            launcher.width = root.width
            launcher.height = root.height
            launcher.switcher = switcherStub
            const clock = createTemporaryObject(appComponent, root,
                                                { "title": "Clock", "filePath": "/apps/clock.desktop" })
            const chess = createTemporaryObject(appComponent, root,
                                                { "title": "Chess", "filePath": "/apps/chess.desktop" })
            launcher.launcherFolderModel.allItems.apps = [clock, chess]
            SearchResults.rows = [{ "iconTitle": "Chess", "iconSource": "", "category": "Application",
                                    "extraCaption": "", "iconCaption": "",
                                    "action": { "type": "exec", "desktop_file": "/apps/chess.desktop" } }]
            const searchPanel = findItem(launcher, (child) => child.searchField !== undefined)
            searchPanel.searchField.text = "Che"
            let row = null
            tryVerify(() => {
                row = findItem(launcher, (child) => child.text === "Chess" && child.visible)
                return row !== null
            })
            waitForRendering(row)
            mouseClick(row)
            compare(chess.launchCount, 1)
            compare(clock.launchCount, 0)
        }

        // Enter in the field opens the result only when there is one
        function test_enterStartsOnlyResult_data() {
            return [
                { tag: "one result", titles: ["Chess"], chess: 1 },
                { tag: "two results", titles: ["Chess", "Clock"], chess: 0 }
            ]
        }

        function test_enterStartsOnlyResult(data) {
            const launcher = createTemporaryObject(launcherComponent, root,
                                                   { "width": root.width, "height": root.height })
            launcher.switcher = switcherStub
            const clock = createTemporaryObject(appComponent, root,
                                                { "title": "Clock", "filePath": "/apps/clock.desktop" })
            const chess = createTemporaryObject(appComponent, root,
                                                { "title": "Chess", "filePath": "/apps/chess.desktop" })
            launcher.launcherFolderModel.allItems.apps = [clock, chess]
            SearchResults.rows = data.titles.map((title) => ({
                "iconTitle": title, "iconSource": "", "category": "Application", "extraCaption": "",
                "iconCaption": "",
                "action": { "type": "exec", "desktop_file": "/apps/" + title.toLowerCase() + ".desktop" }
            }))
            const searchPanel = findItem(launcher, (child) => child.searchField !== undefined)
            const field = searchPanel.searchField
            field.forceActiveFocus()
            field.text = "C"
            const results = findItem(launcher, (child) => child.section !== undefined && child.model !== undefined)
            tryCompare(results, "count", data.titles.length)
            keyClick(Qt.Key_Return)
            compare(chess.launchCount, data.chess)
            compare(clock.launchCount, 0)
            compare(field.text, data.chess ? "" : "C")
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
            compare(searchPanel.height, launcher.height - searchPanel.anchors.bottomMargin)
            searchPanel.cleanup()
            compare(searchPanel.searchActive, false)
            compare(searchPanel.height, panelHeight)
            compare(gridArea.height, gridHeight)
        }

        // A tap on the field does not move it; no keyboard is shown here, so no space is kept free for one
        function test_fieldStaysOnFocus() {
            ConfigurationStore.values = { [alwaysKey]: true }
            const launcher = createTemporaryObject(launcherComponent, root,
                                                   { "width": root.width, "height": root.height })
            const searchPanel = findItem(launcher, (child) => child.searchField !== undefined)
            const field = searchPanel.searchField
            waitForRendering(field)
            const before = field.mapToItem(launcher, 0, 0).y
            mouseClick(field)
            verify(field.activeFocus)
            compare(searchPanel.searchActive, true)
            compare(field.mapToItem(launcher, 0, 0).y, before)
            field.text = "cal"
            compare(field.mapToItem(launcher, 0, 0).y, before)
        }

        // The first result is not under the status bar
        function test_resultsBelowStatusbar() {
            const launcher = createTemporaryObject(launcherComponent, root,
                                                   { "width": root.width, "height": root.height })
            launcher.switcher = switcherStub
            SearchResults.rows = [{ "iconTitle": "Chess", "iconSource": "", "category": "Application",
                                    "extraCaption": "", "iconCaption": "",
                                    "action": { "type": "exec", "desktop_file": "/apps/chess.desktop" } }]
            const searchPanel = findItem(launcher, (child) => child.searchField !== undefined)
            searchPanel.searchField.text = "Che"
            const results = findItem(launcher, (child) => child.section !== undefined && child.model !== undefined)
            verify(results)
            tryCompare(results, "visible", true)
            verify(results.mapToItem(launcher, 0, 0).y >= statusbar.height,
                   "results start at " + results.mapToItem(launcher, 0, 0).y)
        }

        function test_pullNever() {
            ConfigurationStore.values = { [alwaysKey]: false, [onPullKey]: false }
            compare(pullShowsSearch(), false)
        }

        // A tap beside the field takes its focus and ends the search; a tap on the field keeps it
        function test_tapOutsideEndsSearch_data() {
            return [
                { tag: "no text, above the field", text: "", y: 0.3 },
                { tag: "results, below the last one", text: "Che", y: 0.4 },
                { tag: "results, under the status bar", text: "Che", y: 0.02 }
            ]
        }

        function test_tapOutsideEndsSearch(data) {
            ConfigurationStore.values = { [alwaysKey]: true }
            const launcher = createTemporaryObject(launcherComponent, root,
                                                   { "width": root.width, "height": root.height })
            launcher.switcher = switcherStub
            SearchResults.rows = [{ "iconTitle": "Chess", "iconSource": "", "category": "Application",
                                    "extraCaption": "", "iconCaption": "",
                                    "action": { "type": "exec", "desktop_file": "/apps/chess.desktop" } }]
            const searchPanel = findItem(launcher, (child) => child.searchField !== undefined)
            const field = searchPanel.searchField
            waitForRendering(field)
            mouseClick(field)
            field.text = data.text
            waitForRendering(searchPanel)
            mouseClick(field)
            verify(field.activeFocus)
            compare(field.text, data.text)
            mouseClick(launcher, launcher.width / 2, launcher.height * data.y)
            verify(!field.activeFocus)
            compare(field.text, "")
            compare(searchPanel.searchActive, false)
        }

        // Deleting every typed letter ends the search: the app grid is back, not an empty page
        function test_clearedFieldEndsSearch() {
            ConfigurationStore.values = { [alwaysKey]: true }
            const launcher = createTemporaryObject(launcherComponent, root,
                                                   { "width": root.width, "height": root.height })
            const searchPanel = findItem(launcher, (child) => child.searchField !== undefined)
            const gridArea = findItem(launcher, (child) => child.cellWidth !== undefined).parent
            const field = searchPanel.searchField
            waitForRendering(field)
            mouseClick(field)
            keyClick("k")
            keyClick("a")
            compare(field.text, "ka")
            compare(gridArea.visible, false)
            keyClick(Qt.Key_Backspace)
            // One letter left: still searching
            verify(field.activeFocus)
            compare(searchPanel.searchActive, true)
            keyClick(Qt.Key_Backspace)
            compare(field.text, "")
            verify(!field.activeFocus)
            compare(searchPanel.searchActive, false)
            compare(gridArea.visible, true)
        }

        function test_alwaysShowSearchToggle() {
            failOnWarning(/calculateHeight/)
            const launcher = createTemporaryObject(launcherComponent, root)
            const searchPanel = findItem(launcher, (child) => child.searchField !== undefined)
            verify(searchPanel)
            ConfigurationStore.write(alwaysKey, false)
            compare(searchPanel.visible, false)
            ConfigurationStore.write(alwaysKey, true)
            compare(searchPanel.visible, true)
        }
    }
}
