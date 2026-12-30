/*
 * SPDX-FileCopyrightText: 2026 Nemo Mobile contributors
 * SPDX-License-Identifier: BSD-3-Clause
 */

#include <QPointingDevice>
#include <QQuickWindow>
#include <QSignalSpy>
#include <QTest>

#include "swipedetector.h"

// The window is 400 x 800: the edge zones are 20 px wide (the default edgeSize), a swipe needs 400 / 3 px.
class UtSwipeDetector : public QObject {
    Q_OBJECT
private slots:
    void init();
    void cleanup();
    void mouseSwipeUp();
    void shortMoveIsNoSwipe();
    void bottomEdgeSwipeUp();
    void topEdgeSwipeDown();
    void swipeOutOfEdgeIsPlainSwipe();
    void swipeNearEdge_data();
    void swipeNearEdge();
    void edgeSize();
    void touchSwipeLeft();
    void disabled();

private:
    void mouseSwipe(QPoint from, QPoint to);

    QQuickWindow* m_window = nullptr;
    SwipeDetector* m_detector = nullptr;
    QSignalSpy* m_swipes = nullptr;
    QSignalSpy* m_edgeSwipes = nullptr;
};

void UtSwipeDetector::init()
{
    m_window = new QQuickWindow;
    m_window->resize(400, 800);
    m_window->show();
    QVERIFY(QTest::qWaitForWindowExposed(m_window));
    m_detector = new SwipeDetector;
    m_swipes = new QSignalSpy(m_detector, &SwipeDetector::swipeDetected);
    m_edgeSwipes = new QSignalSpy(m_detector, &SwipeDetector::edgeSwipeDetected);
}

void UtSwipeDetector::cleanup()
{
    delete m_swipes;
    delete m_edgeSwipes;
    delete m_detector;
    delete m_window;
}

void UtSwipeDetector::mouseSwipe(QPoint from, QPoint to)
{
    QTest::mousePress(m_window, Qt::LeftButton, Qt::NoModifier, from);
    QTest::mouseMove(m_window, (from + to) / 2);
    QTest::mouseMove(m_window, to);
    QTest::mouseRelease(m_window, Qt::LeftButton, Qt::NoModifier, to);
}

void UtSwipeDetector::mouseSwipeUp()
{
    mouseSwipe(QPoint(200, 600), QPoint(200, 400));
    QCOMPARE(m_swipes->count(), 1);
    QCOMPARE(m_swipes->first().first().value<SwipeDetector::Direction>(), SwipeDetector::Up);
    QCOMPARE(m_edgeSwipes->count(), 0);
}

void UtSwipeDetector::shortMoveIsNoSwipe()
{
    mouseSwipe(QPoint(200, 500), QPoint(200, 420));
    QCOMPARE(m_swipes->count(), 0);
    QCOMPARE(m_edgeSwipes->count(), 0);
}

void UtSwipeDetector::bottomEdgeSwipeUp()
{
    mouseSwipe(QPoint(200, 790), QPoint(200, 500));
    QCOMPARE(m_edgeSwipes->count(), 1);
    QCOMPARE(m_edgeSwipes->first().first().value<SwipeDetector::Edge>(), SwipeDetector::Bottom);
    QCOMPARE(m_swipes->count(), 0);
}

void UtSwipeDetector::topEdgeSwipeDown()
{
    mouseSwipe(QPoint(200, 10), QPoint(200, 300));
    QCOMPARE(m_edgeSwipes->count(), 1);
    QCOMPARE(m_edgeSwipes->first().first().value<SwipeDetector::Edge>(), SwipeDetector::Top);
    QCOMPARE(m_swipes->count(), 0);
}

// A swipe that starts at the top edge and goes sideways is not an edge swipe
void UtSwipeDetector::swipeOutOfEdgeIsPlainSwipe()
{
    mouseSwipe(QPoint(350, 10), QPoint(150, 10));
    QCOMPARE(m_edgeSwipes->count(), 0);
    QCOMPARE(m_swipes->count(), 1);
    QCOMPARE(m_swipes->first().first().value<SwipeDetector::Direction>(), SwipeDetector::LeftDir);
}

// A swipe that starts beside the edge zone belongs to the app or the home screen: for example the drawer of an app
// header in landscape (#310), or a swipe down that closes the switcher (#304)
void UtSwipeDetector::swipeNearEdge_data()
{
    QTest::addColumn<QPoint>("from");
    QTest::addColumn<QPoint>("to");
    QTest::addColumn<SwipeDetector::Direction>("direction");

    QTest::newRow("down from below the top edge") << QPoint(200, 60) << QPoint(200, 400) << SwipeDetector::Down;
    QTest::newRow("up from above the bottom edge") << QPoint(200, 740) << QPoint(200, 400) << SwipeDetector::Up;
    QTest::newRow("right from beside the left edge") << QPoint(60, 400) << QPoint(300, 400)
                                                     << SwipeDetector::RightDir;
    QTest::newRow("left from beside the right edge") << QPoint(340, 400) << QPoint(100, 400)
                                                     << SwipeDetector::LeftDir;
}

void UtSwipeDetector::swipeNearEdge()
{
    QFETCH(QPoint, from);
    QFETCH(QPoint, to);
    QFETCH(SwipeDetector::Direction, direction);
    mouseSwipe(from, to);
    QCOMPARE(m_edgeSwipes->count(), 0);
    QCOMPARE(m_swipes->count(), 1);
    QCOMPARE(m_swipes->first().first().value<SwipeDetector::Direction>(), direction);
}

void UtSwipeDetector::edgeSize()
{
    QSignalSpy edgeSizeChanged(m_detector, &SwipeDetector::edgeSizeChanged);
    m_detector->setEdgeSize(80);
    QCOMPARE(edgeSizeChanged.count(), 1);
    QCOMPARE(m_detector->edgeSize(), 80.0);
    mouseSwipe(QPoint(60, 400), QPoint(300, 400));
    QCOMPARE(m_edgeSwipes->count(), 1);
    QCOMPARE(m_edgeSwipes->first().first().value<SwipeDetector::Edge>(), SwipeDetector::Left);
    QCOMPARE(m_swipes->count(), 0);
}

void UtSwipeDetector::touchSwipeLeft()
{
    QPointingDevice* device = QTest::createTouchDevice();
    QTest::touchEvent(m_window, device).press(0, QPoint(280, 400));
    QTest::touchEvent(m_window, device).move(0, QPoint(200, 400));
    QTest::touchEvent(m_window, device).move(0, QPoint(100, 400));
    QTest::touchEvent(m_window, device).release(0, QPoint(100, 400));
    QCOMPARE(m_swipes->count(), 1);
    QCOMPARE(m_swipes->first().first().value<SwipeDetector::Direction>(), SwipeDetector::LeftDir);
    QCOMPARE(m_edgeSwipes->count(), 0);
}

void UtSwipeDetector::disabled()
{
    QSignalSpy enabledChanged(m_detector, &SwipeDetector::enabledChanged);
    m_detector->setEnabled(false);
    QCOMPARE(enabledChanged.count(), 1);
    mouseSwipe(QPoint(200, 600), QPoint(200, 400));
    mouseSwipe(QPoint(200, 790), QPoint(200, 500));
    QCOMPARE(m_swipes->count(), 0);
    QCOMPARE(m_edgeSwipes->count(), 0);
}

QTEST_MAIN(UtSwipeDetector)

#include "ut_swipedetector.moc"
