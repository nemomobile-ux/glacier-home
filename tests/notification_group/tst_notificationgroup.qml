import QtQuick
import QtTest
import org.nemomobile.lipstick

import "../../src/qml/notifications"

// A group of notifications of one app opens and folds; the group below follows its items at every moment
Item {
    id: root
    width: 720
    height: 1600

    Component {
        id: notificationComponent
        QtObject {
            property string appName
            property string summary
            property string body
            property string appIcon
            property var hints: ({})
            property var timestamp: new Date()
            property real progress: 0
            property bool hasProgress: false
            property var remoteActions: []
            property bool userRemovable: true
            signal actionInvoked(string action)
        }
    }

    NotificationGroupList {
        id: list
        width: root.width
    }

    TestCase {
        name: "NotificationGroup"
        when: windowShown

        function initTestCase() {
            const model = list.data.find((child) => child.append !== undefined && child.count !== undefined)
            for (let i = 0; i < 4; i++) {
                model.append({ "object": createTemporaryObject(notificationComponent, root,
                                                               { "appName": "Messages", "summary": "Message " + i }) })
            }
            model.append({ "object": createTemporaryObject(notificationComponent, root,
                                                           { "appName": "Mail", "summary": "Mail" }) })
            tryCompare(list.notificationGroups, "length", 2)
        }

        function groups() {
            return list.children.filter((child) => child.expanded !== undefined)
        }

        // The column of notifications in a group
        function itemsOf(group) {
            return group.children.find((child) => child.spacing !== undefined)
        }

        // The group is as high as its notifications (and the stacked cards under them) at every frame, so that no
        // gap opens below a group and the next group is not drawn over it
        function checkWhileAnimating(expanded) {
            const messages = groups().find((group) => group.groupKey === "Messages")
            verify(messages)
            list.expandedGroups = { "Messages": expanded }
            let worst = 0
            for (let i = 0; i < 25; i++) {
                const wanted = itemsOf(messages).height + (messages.stacked ? messages.stackOffset * 2 : 0)
                worst = Math.max(worst, Math.abs(messages.height - wanted))
                wait(16)
            }
            compare(messages.expanded, expanded)
            verify(worst < 1, "the group differs from its notifications by " + Math.round(worst) + " px")
        }

        function test_openWithoutOverlap() {
            checkWhileAnimating(true)
        }

        function test_foldWithoutGap() {
            checkWhileAnimating(true)
            wait(400)
            checkWhileAnimating(false)
        }
    }
}
