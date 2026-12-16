// This file is part of colorful-home, a nice user experience for touchscreens.
//
// Permission is hereby granted, free of charge, to any person obtaining a copy
// of this software and associated documentation files (the "Software"), to deal
// in the Software without restriction, including without limitation the rights
// to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
// copies of the Software, and to permit persons to whom the Software is
// furnished to do so, subject to the following conditions:
//
// The above copyright notice and this permission notice shall be included in
// all copies or substantial portions of the Software.
//
// THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
// IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
// AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
// LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
// OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
// SOFTWARE.
//
// Copyright (c) 2012, Timur Kristóf <venemo@fedoraproject.org>
// Copyright (C) 2024 Chupligin Sergey (NeoChapay) <neochapay@gmail.com>

import QtQuick

PathView {
    id: pager
    highlightRangeMode: PathView.StrictlyEnforceRange
    preferredHighlightBegin: 0.5
    preferredHighlightEnd: 0.5
    highlightMoveDuration: 200
    snapMode: PathView.SnapOneItem
    dragMargin: height / 2

    // The home screen is turned by 90 or 270 degrees: the pages are beside each other along the y axis of the screen
    property bool turned: false

    // PathView takes over only mouse drags from its pages; a touch swipe needs this handler
    DragHandler {
        property real startOffset: 0
        property real lastX: 0
        target: null
        // The axes are the ones of the screen, the centroid is in the coordinates of the pager
        xAxis.enabled: !pager.turned
        yAxis.enabled: pager.turned
        acceptedDevices: PointerDevice.TouchScreen
        grabPermissions: PointerHandler.CanTakeOverFromItems
        onActiveChanged: {
            if (active) {
                snapAnimation.stop()
                startOffset = pager.offset
                lastX = 0
                return
            }
            let page = Math.round(startOffset)
            if (lastX < -pager.width / 6) {
                page = page - 1
            } else if (lastX > pager.width / 6) {
                page = page + 1
            }
            // offset wraps between 0 and count; start from the value that did not wrap
            snapAnimation.from = startOffset + lastX / pager.width
            snapAnimation.to = page
            snapAnimation.start()
        }
        onActiveTranslationChanged: {
            lastX = centroid.position.x - centroid.pressPosition.x
            pager.offset = startOffset + lastX / pager.width
        }
    }

    NumberAnimation {
        id: snapAnimation
        target: pager
        property: "offset"
        duration: 200
    }

    path: Path {
        startX: - width * model.count / 2 + width / 2
        startY: height / 2
        PathLine {
            x: width * model.count / 2 + width / 2
            y: height / 2
        }
    }
}
