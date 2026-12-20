/*
 * SPDX-FileCopyrightText: 2026 Nemo Mobile contributors
 * SPDX-License-Identifier: BSD-3-Clause
 */

import QtQuick
import org.nemomobile.glacier

// The widgets of one place, see doc/widgets.md. A widget that fails to load takes no space.
Column {
    id: widgetArea

    property alias place: widgetModel.place
    property alias order: widgetModel.order
    property alias limit: widgetModel.limit
    property alias path: widgetModel.path
    readonly property alias count: widgetModel.count
    // false: widgets with private data show only a summary
    property bool showPrivateData: true
    property color backgroundColor: "transparent"
    property real backgroundOpacity: 1
    property real backgroundRadius: 0

    GlacierWidgetModel {
        id: widgetModel
    }

    Repeater {
        model: widgetModel
        delegate: Loader {
            id: widgetLoader

            required property string widgetId
            required property url widgetSource
            required property bool privateData

            width: widgetArea.width
            visible: status === Loader.Ready
            asynchronous: true
            source: widgetSource

            onStatusChanged: {
                if (status === Loader.Error) {
                    console.warn("The widget", widgetId, "does not load:", widgetSource)
                }
            }

            onLoaded: {
                if ("place" in item) {
                    item.place = widgetArea.place
                }
                if ("showDetails" in item) {
                    item.showDetails = Qt.binding(() => widgetArea.showPrivateData || !widgetLoader.privateData)
                }
            }

            Rectangle {
                anchors.fill: parent
                z: -1
                color: widgetArea.backgroundColor
                opacity: widgetArea.backgroundOpacity
                radius: widgetArea.backgroundRadius
            }
        }
    }
}
