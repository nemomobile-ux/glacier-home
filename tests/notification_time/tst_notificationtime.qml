// SPDX-License-Identifier: BSD-3-Clause
import QtQuick
import QtTest

import "../../src/qml/notifications"

// The age of a notification in English: "1 hour ago", "22 hours ago"
Item {
    id: root
    width: 720
    height: 400

    readonly property var ages: [
        { seconds: 30, text: "Just now" },
        { seconds: 60, text: "1 minute ago" },
        { seconds: 5 * 60, text: "5 minutes ago" },
        { seconds: 60 * 60, text: "1 hour ago" },
        { seconds: 22 * 60 * 60, text: "22 hours ago" },
        { seconds: 24 * 60 * 60, text: "1 day ago" },
        { seconds: 3 * 24 * 60 * 60, text: "3 days ago" },
        { seconds: 31 * 24 * 60 * 60, text: "1 month ago" },
        { seconds: 61 * 24 * 60 * 60, text: "2 months ago" },
        { seconds: 366 * 24 * 60 * 60, text: "1 year ago" },
        { seconds: 3 * 366 * 24 * 60 * 60, text: "3 years ago" }
    ]

    Repeater {
        id: list
        model: root.ages.map(age => ({
            appName: "Messages", summary: "Summary", body: "Body", appIcon: "", hints: {},
            timestamp: new Date(Date.now() - age.seconds * 1000), progress: 0, hasProgress: false,
            remoteActions: [], userRemovable: true
        }))
        delegate: NotificationItem {
            width: 720
        }
    }

    TestCase {
        name: "NotificationTime"
        when: windowShown

        function test_timeAgo_data() {
            return root.ages.map((age, index) => ({ tag: age.text, index: index, text: age.text }))
        }

        function test_timeAgo(data) {
            const item = list.itemAt(data.index) as NotificationItem
            item.refreshTimestamp()
            compare(item.timeAgo, data.text)
        }
    }
}
