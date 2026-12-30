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

#include "swipedetector.h"

#include <QCoreApplication>
#include <QEvent>
#include <QMouseEvent>
#include <QQuickWindow>
#include <QTouchEvent>
#include <QtMath>

SwipeDetector::SwipeDetector(QObject* parent)
    : QObject(parent)
    , m_enabled(true)
    , m_tracking(false)
    , m_trackingTouch(false)
    , m_edgeGesture(false)
    , m_threeFingerCandidate(false)
    , m_edge(Top)
    , m_start()
    , m_last()
    , m_deltaX(0)
    , m_deltaY(0)
    , m_orientation(0)
    , m_edgeSize(20)
{
    if (QCoreApplication::instance()) {
        QCoreApplication::instance()->installEventFilter(this);
    }
}

bool SwipeDetector::enabled() const
{
    return m_enabled;
}

void SwipeDetector::setEnabled(bool enabled)
{
    if (m_enabled == enabled) {
        return;
    }
    m_enabled = enabled;
    emit enabledChanged();
}

bool SwipeDetector::active() const
{
    return m_tracking;
}

qreal SwipeDetector::deltaX() const
{
    return m_deltaX;
}

qreal SwipeDetector::deltaY() const
{
    return m_deltaY;
}

bool SwipeDetector::edgeGesture() const
{
    return m_edgeGesture;
}

int SwipeDetector::edge() const
{
    return static_cast<int>(m_edge);
}

int SwipeDetector::orientation() const
{
    return m_orientation;
}

void SwipeDetector::setOrientation(int orientation)
{
    const int normalized = ((orientation % 360) + 360) % 360;
    if (m_orientation == normalized) {
        return;
    }
    m_orientation = normalized;
    emit orientationChanged();
}

qreal SwipeDetector::edgeSize() const
{
    return m_edgeSize;
}

void SwipeDetector::setEdgeSize(qreal edgeSize)
{
    if (qFuzzyCompare(m_edgeSize, edgeSize)) {
        return;
    }
    m_edgeSize = edgeSize;
    emit edgeSizeChanged();
}

QPointF SwipeDetector::mapPoint(const QPointF& pos, qreal width, qreal height) const
{
    switch (m_orientation) {
    case 90:
        return QPointF(pos.y(), width - pos.x());
    case 180:
        return QPointF(width - pos.x(), height - pos.y());
    case 270:
        return QPointF(height - pos.y(), pos.x());
    default:
        return pos;
    }
}

void SwipeDetector::mapSize(qreal& width, qreal& height) const
{
    if (m_orientation == 90 || m_orientation == 270) {
        const qreal tmp = width;
        width = height;
        height = tmp;
    }
}

bool SwipeDetector::eventFilter(QObject* obj, QEvent* event)
{
    if (!m_enabled) {
        return QObject::eventFilter(obj, event);
    }

    QQuickWindow* window = qobject_cast<QQuickWindow*>(obj);
    if (!window) {
        return QObject::eventFilter(obj, event);
    }

    qreal width = window->width();
    qreal height = window->height();
    const qreal rawWidth = width;
    const qreal rawHeight = height;
    mapSize(width, height);

    switch (event->type()) {
    case QEvent::MouseButtonPress: {
        QMouseEvent* mouseEvent = static_cast<QMouseEvent*>(event);
        if (mouseEvent->source() == Qt::MouseEventSynthesizedByQt) {
            break;
        }
        if (m_trackingTouch) {
            break;
        }
        if (mouseEvent->button() == Qt::LeftButton) {
            m_trackingTouch = false;
            handlePress(mapPoint(mouseEvent->position(), rawWidth, rawHeight), width, height);
        }
        break;
    }
    case QEvent::MouseMove: {
        QMouseEvent* mouseEvent = static_cast<QMouseEvent*>(event);
        if (mouseEvent->source() == Qt::MouseEventSynthesizedByQt) {
            break;
        }
        if (m_trackingTouch) {
            break;
        }
        if (m_tracking && (mouseEvent->buttons() & Qt::LeftButton)) {
            handleMove(mapPoint(mouseEvent->position(), rawWidth, rawHeight));
        }
        break;
    }
    case QEvent::MouseButtonRelease: {
        QMouseEvent* mouseEvent = static_cast<QMouseEvent*>(event);
        if (mouseEvent->source() == Qt::MouseEventSynthesizedByQt) {
            break;
        }
        if (m_trackingTouch) {
            break;
        }
        if (m_tracking && mouseEvent->button() == Qt::LeftButton) {
            handleRelease(mapPoint(mouseEvent->position(), rawWidth, rawHeight), width, height);
        }
        break;
    }
    case QEvent::TouchBegin: {
        QTouchEvent* touchEvent = static_cast<QTouchEvent*>(event);
        if (!touchEvent->points().isEmpty()) {
            m_trackingTouch = true;
            handlePress(mapPoint(touchEvent->points().first().position(), rawWidth, rawHeight), width, height);
            m_threeFingerCandidate = touchEvent->points().size() >= 3;
        }
        break;
    }
    case QEvent::TouchUpdate: {
        QTouchEvent* touchEvent = static_cast<QTouchEvent*>(event);
        if (m_tracking && m_trackingTouch && !touchEvent->points().isEmpty()) {
            if (!m_threeFingerCandidate && touchEvent->points().size() >= 3) {
                m_threeFingerCandidate = true;
            }
            handleMove(mapPoint(touchEvent->points().first().position(), rawWidth, rawHeight));
        }
        break;
    }
    case QEvent::TouchEnd:
    case QEvent::TouchCancel: {
        QTouchEvent* touchEvent = static_cast<QTouchEvent*>(event);
        if (m_tracking && m_trackingTouch) {
            if (touchEvent && touchEvent->points().size() >= 3) {
                m_threeFingerCandidate = true;
            }
            if (!touchEvent->points().isEmpty()) {
                handleRelease(mapPoint(touchEvent->points().first().position(), rawWidth, rawHeight), width, height);
            } else {
                handleRelease(m_last, width, height);
            }
        }
        m_trackingTouch = false;
        break;
    }
    default:
        break;
    }

    return QObject::eventFilter(obj, event);
}

void SwipeDetector::handlePress(const QPointF& pos, qreal width, qreal height)
{
    m_tracking = true;
    m_start = pos;
    m_last = pos;
    m_deltaX = 0;
    m_deltaY = 0;
    m_edgeGesture = false;
    m_threeFingerCandidate = false;
    m_edge = Top;

    if (pos.y() <= m_edgeSize) {
        m_edgeGesture = true;
        m_edge = Top;
    } else if (pos.y() >= height - m_edgeSize) {
        m_edgeGesture = true;
        m_edge = Bottom;
    } else if (pos.x() <= m_edgeSize) {
        m_edgeGesture = true;
        m_edge = Left;
    } else if (pos.x() >= width - m_edgeSize) {
        m_edgeGesture = true;
        m_edge = Right;
    }
    emit activeChanged();
    emit deltaChanged();
}

void SwipeDetector::handleMove(const QPointF& pos)
{
    m_last = pos;
    m_deltaX = pos.x() - m_start.x();
    m_deltaY = pos.y() - m_start.y();
    emit deltaChanged();
}

void SwipeDetector::handleRelease(const QPointF& pos, qreal width, qreal height)
{
    if (!m_tracking) {
        return;
    }
    m_tracking = false;
    m_deltaX = pos.x() - m_start.x();
    m_deltaY = pos.y() - m_start.y();
    emit deltaChanged();

    const QPointF delta = pos - m_start;
    const qreal minDim = qMin(width, height);
    const qreal swipeThreshold = minDim / 3.0;

    const qreal absX = qAbs(delta.x());
    const qreal absY = qAbs(delta.y());

    if (m_threeFingerCandidate && delta.x() >= (width / 2.0) && absX >= absY) {
        emit threeFingerSwipeDetected();
        emit activeChanged();
        m_threeFingerCandidate = false;
        return;
    }

    bool hasDirection = false;
    Direction direction = Up;

    if (absX >= absY && absX >= swipeThreshold) {
        hasDirection = true;
        direction = delta.x() > 0 ? RightDir : LeftDir;
    } else if (absY > absX && absY >= swipeThreshold) {
        hasDirection = true;
        direction = delta.y() > 0 ? Down : Up;
    }

    if (m_edgeGesture && hasDirection) {
        bool inward = false;
        if (m_edge == Top && direction == Down) {
            inward = true;
        } else if (m_edge == Bottom && direction == Up) {
            inward = true;
        } else if (m_edge == Left && direction == RightDir) {
            inward = true;
        } else if (m_edge == Right && direction == LeftDir) {
            inward = true;
        }

        if (inward) {
            emit edgeSwipeDetected(m_edge);
            emit activeChanged();
            return;
        }
    }

    if (hasDirection) {
        emit swipeDetected(direction);
    }
    emit activeChanged();
}
