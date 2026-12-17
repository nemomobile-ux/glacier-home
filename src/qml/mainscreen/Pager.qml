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

    // Like offset, but it does not wrap at 0 and count
    property real position: 0
    onPositionChanged: offset = position

    // PathView takes over only mouse drags from its pages; a touch swipe needs this handler
    DragHandler {
        property real startPosition: 0
        property int startPage: 0
        property real lastX: 0
        // The last moves of the finger, to tell a flick from a slow drag
        property var moves: []
        target: null
        // The axes are the ones of the screen, the centroid is in the coordinates of the pager
        xAxis.enabled: !pager.turned
        yAxis.enabled: pager.turned
        acceptedDevices: PointerDevice.TouchScreen
        grabPermissions: PointerHandler.CanTakeOverFromItems

        // Direction of a flick: -1 to the left, 1 to the right, 0 for a slow drag or a finger that rested
        function flickDirection() {
            const now = Date.now()
            const recent = moves.filter(move => now - move.time < 100)
            if (recent.length < 2) {
                return 0
            }
            const first = recent[0]
            const last = recent[recent.length - 1]
            const pagesPerSecond = (last.x - first.x) / pager.width * 1000 / Math.max(1, last.time - first.time)
            return Math.abs(pagesPerSecond) < 0.8 ? 0 : Math.sign(pagesPerSecond)
        }

        onActiveChanged: {
            if (active) {
                // A swipe during the animation counts from the page where the animation would end
                if (snapAnimation.running) {
                    snapAnimation.stop()
                    startPage = snapAnimation.to
                } else {
                    pager.position = pager.offset
                    startPage = Math.round(pager.position)
                }
                startPosition = pager.position
                lastX = 0
                moves = []
                return
            }
            const flick = flickDirection()
            let page = startPage
            if (flick !== 0) {
                // A flick back to the start cancels the swipe
                if (flick === Math.sign(lastX)) {
                    page += flick
                }
            } else if (Math.abs(lastX) > pager.width / 6) {
                page += Math.sign(lastX)
            }
            snapAnimation.from = pager.position
            snapAnimation.to = page
            snapAnimation.start()
        }
        onActiveTranslationChanged: {
            lastX = centroid.position.x - centroid.pressPosition.x
            moves = moves.slice(-9).concat({x: lastX, time: Date.now()})
            pager.position = startPosition + lastX / pager.width
        }
    }

    NumberAnimation {
        id: snapAnimation
        target: pager
        property: "position"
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
