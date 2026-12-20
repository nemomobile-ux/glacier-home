/*
 * SPDX-FileCopyrightText: 2026 Nemo Mobile contributors
 * SPDX-License-Identifier: BSD-3-Clause
 */

#include <QQmlContext>
#include <QQmlEngine>
#include <QtQuickTest>

#include "widgetmodel.h"

class Setup : public QObject {
    Q_OBJECT
public slots:
    void qmlEngineAvailable(QQmlEngine* engine)
    {
        qmlRegisterType<WidgetModel>("org.nemomobile.glacier", 1, 0, "GlacierWidgetModel");
        engine->rootContext()->setContextProperty("testWidgetsPath", QUICK_TEST_SOURCE_DIR "/widgets");
    }
};

QUICK_TEST_MAIN_WITH_SETUP(widget_area, Setup)

#include "tst_widgetarea.moc"
