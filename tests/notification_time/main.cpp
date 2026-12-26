// SPDX-License-Identifier: BSD-3-Clause

#include <QCoreApplication>
#include <QLocale>
#include <QTranslator>
#include <QtQuickTest>

// Loads the English translation from the build tree, as main.cpp of glacier-home does from the system
class Setup : public QObject {
    Q_OBJECT
public slots:
    void applicationAvailable()
    {
        QTranslator* translator = new QTranslator(qApp);
        if (translator->load(QLocale(QLocale::English, QLocale::UnitedStates), "glacier-home", "_", TRANSLATIONS_DIR)) {
            qApp->installTranslator(translator);
        }
    }
};

QUICK_TEST_MAIN_WITH_SETUP(notification_time, Setup)

#include "main.moc"
