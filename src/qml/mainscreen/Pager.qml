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

    // True while a finger scrolls a horizontal list on a page (the cards of the switcher): the page does not turn
    property bool nestedSwipe: false
    // The own drag of the PathView would move the page under the list and leave it there
    interactive: !nestedSwipe

    // The innermost visible list under the point (in the coordinates of item) that can scroll sideways, or null.
    // All children are searched: on the switcher page other items lie over the list of cards.
    function horizontalFlickableAt(item, point) {
        for (let i = item.children.length - 1; i >= 0; i--) {
            const child = item.children[i]
            if (!child.visible) {
                continue
            }
            const childPoint = item.mapToItem(child, point.x, point.y)
            const inner = horizontalFlickableAt(child, childPoint)
            if (inner) {
                return inner
            }
            // A list that keeps its current item in the middle scrolls even when its items are narrower than it
            const scrolls = child.contentWidth > child.width + 1
                    || (child.highlightRangeMode === ListView.StrictlyEnforceRange && child.count > 1)
            if (child.flickableDirection !== undefined && child.flickableDirection !== Flickable.VerticalFlick
                    && scrolls && child.contains(childPoint)) {
                return child
            }
        }
        return null
    }

    // PathView takes over only mouse drags from its pages; a touch swipe needs this handler
    DragHandler {
        property Item flickable: null
        property bool decided: false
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
        // The centroid moves before the swipe starts: at the press, find the list; at the first move, decide whether
        // the list scrolls, so the page does not turn unless the list is at its end in that direction
        onCentroidChanged: {
            if (active) {
                return
            }
            const press = centroid.pressPosition
            const now = centroid.position
            if (now.x === press.x && now.y === press.y) {
                decided = false
                flickable = pager.horizontalFlickableAt(pager, press)
                // Held until the first move tells the direction: the first move can be longer than the threshold
                pager.nestedSwipe = flickable !== null
                if (pager.nestedSwipe) {
                    dragThreshold = 32767
                } else {
                    dragThreshold = undefined
                }
                return
            }
            if (decided || !flickable) {
                return
            }
            const listPress = pager.mapToItem(flickable, press.x, press.y)
            const listNow = pager.mapToItem(flickable, now.x, now.y)
            const dx = listNow.x - listPress.x
            if (Math.abs(dx) < 2) {
                return
            }
            decided = true
            let atStart = flickable.atXBeginning
            let atEnd = flickable.atXEnd
            // A list that keeps its current item in the middle never reaches its ends: look at the item in the
            // middle, as such a list may have no current item (the switcher)
            if (flickable.highlightRangeMode === ListView.StrictlyEnforceRange) {
                const middle = flickable.indexAt(
                        flickable.contentX + (flickable.preferredHighlightBegin + flickable.preferredHighlightEnd) / 2,
                        flickable.contentY + flickable.height / 2)
                atStart = middle <= 0
                atEnd = middle >= flickable.count - 1
            }
            // Over a list that can still scroll, the swipe is left to the list
            pager.nestedSwipe = dx > 0 ? !atStart : !atEnd
            if (!pager.nestedSwipe) {
                dragThreshold = undefined
            }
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
