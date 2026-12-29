/****************************************************************************************
**
** Copyright (C) 2026 Chupligin Sergey <neochapay@gmail.com>
** All rights reserved.
**
** You may use this file under the terms of BSD license as follows:
**
** Redistribution and use in source and binary forms, with or without
** modification, are permitted provided that the following conditions are met:
**     * Redistributions of source code must retain the above copyright
**       notice, this list of conditions and the following disclaimer.
**     * Redistributions in binary form must reproduce the above copyright
**       notice, this list of conditions and the following disclaimer in the
**       documentation and/or other materials provided with the distribution.
**     * Neither the name of the author nor the
**       names of its contributors may be used to endorse or promote products
**       derived from this software without specific prior written permission.
**
** THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS" AND
** ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE IMPLIED
** WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE
** DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDERS OR CONTRIBUTORS BE LIABLE FOR
** ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES
** (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES;
** LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND
** ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT
** (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF THIS
** SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
**
****************************************************************************************/

#ifndef SWIPEDETECTOR_H
#define SWIPEDETECTOR_H

#include <QObject>
#include <QPointF>

class SwipeDetector : public QObject {
    Q_OBJECT
    Q_PROPERTY(bool enabled READ enabled WRITE setEnabled NOTIFY enabledChanged)
    Q_PROPERTY(bool active READ active NOTIFY activeChanged)
    Q_PROPERTY(qreal deltaX READ deltaX NOTIFY deltaChanged)
    Q_PROPERTY(qreal deltaY READ deltaY NOTIFY deltaChanged)
    Q_PROPERTY(bool edgeGesture READ edgeGesture NOTIFY activeChanged)
    Q_PROPERTY(int edge READ edge NOTIFY activeChanged)
    Q_PROPERTY(int orientation READ orientation WRITE setOrientation NOTIFY orientationChanged)
    Q_PROPERTY(qreal edgeSize READ edgeSize WRITE setEdgeSize NOTIFY edgeSizeChanged)

public:
    enum Edge {
        Top = 0,
        Bottom,
        Left,
        Right
    };
    Q_ENUM(Edge)

    enum Direction {
        Up = 0,
        Down,
        LeftDir,
        RightDir
    };
    Q_ENUM(Direction)

    explicit SwipeDetector(QObject* parent = nullptr);

    bool enabled() const;
    void setEnabled(bool enabled);
    bool active() const;
    qreal deltaX() const;
    qreal deltaY() const;
    bool edgeGesture() const;
    int edge() const;
    int orientation() const;
    void setOrientation(int orientation);
    qreal edgeSize() const;
    void setEdgeSize(qreal edgeSize);

signals:
    void enabledChanged();
    void activeChanged();
    void deltaChanged();
    void orientationChanged();
    void edgeSizeChanged();
    void edgeSwipeDetected(SwipeDetector::Edge edge);
    void swipeDetected(SwipeDetector::Direction direction);
    void threeFingerSwipeDetected();

protected:
    bool eventFilter(QObject* obj, QEvent* event) override;

private:
    QPointF mapPoint(const QPointF& pos, qreal width, qreal height) const;
    void mapSize(qreal& width, qreal& height) const;
    void handlePress(const QPointF& pos, qreal width, qreal height);
    void handleMove(const QPointF& pos);
    void handleRelease(const QPointF& pos, qreal width, qreal height);

    bool m_enabled;
    bool m_tracking;
    bool m_trackingTouch;
    bool m_edgeGesture;
    bool m_threeFingerCandidate;
    Edge m_edge;
    QPointF m_start;
    QPointF m_last;
    qreal m_deltaX;
    qreal m_deltaY;
    int m_orientation;
    qreal m_edgeSize;
};

#endif // SWIPEDETECTOR_H
