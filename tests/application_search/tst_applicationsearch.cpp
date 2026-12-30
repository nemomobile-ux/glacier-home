// SPDX-License-Identifier: BSD-3-Clause

#include <QPluginLoader>
#include <QTemporaryDir>
#include <QTest>

#include <search/glaciersearchplugin.h>

class TstApplicationSearch : public QObject {
    Q_OBJECT
private slots:
    void initTestCase();
    void search_data();
    void search();
    void actionNamesDesktopFile();

private:
    QStringList titles(const QString& searchString);

    QTemporaryDir m_home;
    GlacierSearchPlugin* m_plugin = nullptr;
};

void TstApplicationSearch::initTestCase()
{
    // The launcher model of the plugin reads only the test desktop file
    qputenv("XDG_DATA_DIRS", DATA_DIR);
    qputenv("XDG_DATA_HOME", m_home.path().toUtf8());
    qputenv("XDG_CONFIG_HOME", m_home.path().toUtf8());

    QPluginLoader loader(PLUGIN_FILE);
    m_plugin = qobject_cast<GlacierSearchPlugin*>(loader.instance());
    QVERIFY2(m_plugin, qPrintable(loader.errorString()));
    QTRY_COMPARE(titles("Calendar"), QStringList { "Calendar" });
}

QStringList TstApplicationSearch::titles(const QString& searchString)
{
    QStringList found { "no answer" };
    QMetaObject::Connection connection = connect(m_plugin, &GlacierSearchPlugin::searchResultReady, this,
        [&found](QList<GlacierSearchPlugin::SearchResult> results) {
            found.clear();
            for (const GlacierSearchPlugin::SearchResult& result : results) {
                found << result.iconTitle;
            }
        });
    m_plugin->search(searchString);
    disconnect(connection);
    return found;
}

void TstApplicationSearch::search_data()
{
    QTest::addColumn<QString>("searchString");
    QTest::addColumn<QStringList>("result");

    QTest::newRow("lower case") << "calendar" << QStringList { "Calendar" };
    QTest::newRow("upper case") << "CAL" << QStringList { "Calendar" };
    QTest::newRow("middle of the name") << "END" << QStringList { "Calendar" };
    QTest::newRow("no match clears the results") << "clock" << QStringList {};
    QTest::newRow("space after the word") << "calendar " << QStringList { "Calendar" };
    QTest::newRow("space before the word") << " cal" << QStringList { "Calendar" };
    QTest::newRow("only spaces") << "  " << QStringList {};
}

void TstApplicationSearch::search()
{
    QFETCH(QString, searchString);
    QFETCH(QStringList, result);
    QCOMPARE(titles(searchString), result);
}

// The launcher finds the app by its desktop file: an index differs between the flat list of apps and the folders
void TstApplicationSearch::actionNamesDesktopFile()
{
    QList<GlacierSearchPlugin::SearchResult> found;
    QMetaObject::Connection connection = connect(m_plugin, &GlacierSearchPlugin::searchResultReady, this,
        [&found](QList<GlacierSearchPlugin::SearchResult> results) { found = results; });
    m_plugin->search("Calendar");
    disconnect(connection);
    QCOMPARE(found.size(), 1);
    QCOMPARE(found.first().action.value("type").toString(), QString("exec"));
    QVERIFY(found.first().action.value("desktop_file").toString().endsWith("/applications/test-calendar.desktop"));
}

QTEST_GUILESS_MAIN(TstApplicationSearch)

#include "tst_applicationsearch.moc"
