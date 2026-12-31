/*
 * SPDX-FileCopyrightText: 2026 Nemo Mobile contributors
 * SPDX-License-Identifier: BSD-3-Clause
 */

#include <QFile>
#include <QStandardPaths>
#include <QTest>

#include "homescreenappmodel.h"

class UtHomescreenAppModel : public QObject {
    Q_OBJECT
private slots:
    void initTestCase();
    void folderOrder();
};

void UtHomescreenAppModel::initTestCase()
{
    // The layout file goes to a test folder, not to the configuration of the user
    QStandardPaths::setTestModeEnabled(true);
    QFile::remove(QStandardPaths::writableLocation(QStandardPaths::ConfigLocation) + "/glacier-home/homescreen.json");
}

// An app moved in a home screen folder keeps its place, also after a restart
void UtHomescreenAppModel::folderOrder()
{
    QString folderId;
    {
        HomescreenAppModel model;
        model.addDesktopApp("a.desktop", 0, 0, 3);
        model.addDesktopApp("b.desktop", 1, 0, 3);
        model.createDesktopFolder("a.desktop", "b.desktop", 0, 0, 3);
        for (int row = 0; row < model.rowCount(); ++row) {
            const QModelIndex idx = model.index(row, 0);
            if (model.data(idx, HomescreenAppModel::FolderAppsRole).toStringList().contains("a.desktop")) {
                folderId = model.data(idx, HomescreenAppModel::FolderIdRole).toString();
            }
        }
        QVERIFY(!folderId.isEmpty());
        model.addAppToDesktopFolder(folderId, "c.desktop");
        model.addAppToDesktopFolder(folderId, "d.desktop");
        QCOMPARE(model.desktopFolderApps(folderId), QStringList({ "a.desktop", "b.desktop", "c.desktop", "d.desktop" }));

        // The folder view shows only installed apps: d.desktop is missing from the list and stays at the end
        model.setDesktopFolderOrder(folderId, { "/usr/share/applications/c.desktop", "a.desktop", "b.desktop" });
        QCOMPARE(model.desktopFolderApps(folderId), QStringList({ "c.desktop", "a.desktop", "b.desktop", "d.desktop" }));
    }

    HomescreenAppModel reloaded;
    QCOMPARE(reloaded.desktopFolderApps(folderId), QStringList({ "c.desktop", "a.desktop", "b.desktop", "d.desktop" }));
}

QTEST_GUILESS_MAIN(UtHomescreenAppModel)
#include "ut_homescreenappmodel.moc"
