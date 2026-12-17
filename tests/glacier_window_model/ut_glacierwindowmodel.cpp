/*
 * SPDX-FileCopyrightText: 2026 Nemo Mobile contributors
 * SPDX-License-Identifier: BSD-3-Clause
 */

#include <QTest>

#include "glacierwindowmodel.h"

class UtGlacierWindowModel : public QObject {
    Q_OBJECT
private slots:
    void belongsTo_data();
    void belongsTo();
    void sameTitleOfAnotherApp();
};

void UtGlacierWindowModel::belongsTo_data()
{
    QTest::addColumn<QString>("appId");
    QTest::addColumn<QString>("exec");
    QTest::addColumn<bool>("result");

    QTest::newRow("desktop file") << "org.example.calculator" << "calc %U" << true;
    QTest::newRow("program") << "calc" << "/usr/bin/calc --option %U" << true;
    QTest::newRow("program behind env") << "calc" << "env STYLE=Nemo /usr/bin/calc" << true;
    QTest::newRow("domain and program") << "org.other.calc" << "/usr/bin/calc" << true;
    QTest::newRow("title without app ID") << "" << "/usr/bin/calc" << true;
    QTest::newRow("only the title") << "other" << "/usr/bin/calc" << false;
    QTest::newRow("end of another name") << "kcalc" << "/usr/bin/calc" << false;
}

void UtGlacierWindowModel::belongsTo()
{
    QFETCH(QString, appId);
    QFETCH(QString, exec);
    QFETCH(bool, result);
    QCOMPARE(GlacierWindowModel::matchesApp(appId, "Calculator", "Calculator", "org.example.calculator.desktop", exec),
        result);
}

// glacier-contacts and gnome-contacts both have a window called "Contacts"
void UtGlacierWindowModel::sameTitleOfAnotherApp()
{
    QVERIFY(!GlacierWindowModel::matchesApp("glacier-contacts", "Contacts", "Contacts", "org.gnome.Contacts.desktop",
        "gnome-contacts"));
    QVERIFY(GlacierWindowModel::matchesApp("org.gnome.Contacts", "Contacts", "Contacts", "org.gnome.Contacts.desktop",
        "gnome-contacts"));
    QVERIFY(GlacierWindowModel::matchesApp("glacier-contacts", "Contacts", "People", "glacier-contacts.desktop",
        "/usr/bin/glacier-contacts"));
}

QTEST_GUILESS_MAIN(UtGlacierWindowModel)

#include "ut_glacierwindowmodel.moc"
