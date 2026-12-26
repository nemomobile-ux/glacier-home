// SPDX-License-Identifier: BSD-3-Clause
import QtQuick
import QtTest
import Nemo
import "../../src/qml"

// The app grid has about 4 icons per row on a phone (720 px wide, dpScaleFactor 1.3)
Item {
    id: root
    width: 720 * Theme.dpScaleFactor / 1.3
    height: 1440 * Theme.dpScaleFactor / 1.3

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
        name: "LauncherGrid"
        when: windowShown

        function test_fourColumnsOnPhone() {
            const launcher = createTemporaryObject(launcherComponent, root)
            const grid = findItem(launcher, (child) => child.cellWidth !== undefined)
            verify(grid)
            compare(Math.round(grid.width / grid.cellWidth), 4)
        }
    }
}
