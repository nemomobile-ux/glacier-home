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

#ifndef HOMESCREENAPPMODEL_H
#define HOMESCREENAPPMODEL_H

#include <QAbstractListModel>
#include <QStringList>

class HomescreenAppModel : public QAbstractListModel {
    Q_OBJECT

public:
    enum Roles {
        DesktopFileRole = Qt::UserRole + 1,
        LocationRole,
        GridXRole,
        GridYRole,
        PageRole,
        ItemTypeRole,
        WidgetSourceRole,
        WidthCellsRole,
        HeightCellsRole,
        FolderIdRole,
        FolderNameRole,
        FolderColorRole,
        FolderAppsRole
    };
    Q_ENUM(Roles)

    struct Item {
        QString desktopFile;
        QString location;
        int gridX;
        int gridY;
        int page;
        QString itemType;
        QString widgetSource;
        int widthCells;
        int heightCells;
        QString folderId;
        QString folderName;
        QString folderColor;
        QStringList folderApps;
    };

    explicit HomescreenAppModel(QObject* parent = nullptr);

    int rowCount(const QModelIndex& parent = QModelIndex()) const override;
    QVariant data(const QModelIndex& index, int role = Qt::DisplayRole) const override;
    QHash<int, QByteArray> roleNames() const override;

    Q_INVOKABLE void addDockApp(const QString& desktopFile);
    Q_INVOKABLE void removeDockApp(const QString& desktopFile);
    Q_INVOKABLE void moveDockApp(int fromIndex, int toIndex);

    Q_INVOKABLE void addDesktopApp(const QString& desktopFile, int gridX, int gridY, int page);
    Q_INVOKABLE void removeDesktopApp(const QString& desktopFile);
    Q_INVOKABLE void moveDesktopApp(const QString& desktopFile, int gridX, int gridY, int page);

    Q_INVOKABLE void addDesktopWidget(const QString& widgetSource, int gridX, int gridY, int page, int widthCells, int heightCells);
    Q_INVOKABLE void removeDesktopWidget(const QString& widgetSource, int gridX, int gridY, int page);

    Q_INVOKABLE void createDesktopFolder(const QString& appA, const QString& appB, int gridX, int gridY, int page, const QString& name = QString(), const QString& color = QString());
    Q_INVOKABLE void addAppToDesktopFolder(const QString& folderId, const QString& desktopFile);
    Q_INVOKABLE void removeAppFromDesktopFolder(const QString& folderId, const QString& desktopFile);
    Q_INVOKABLE void setDesktopFolderOrder(const QString& folderId, const QStringList& desktopFiles);
    Q_INVOKABLE void renameDesktopFolder(const QString& folderId, const QString& name);
    Q_INVOKABLE void setDesktopFolderColor(const QString& folderId, const QString& color);
    Q_INVOKABLE void deleteDesktopFolder(const QString& folderId);
    Q_INVOKABLE void moveDesktopFolder(const QString& folderId, int gridX, int gridY, int page);
    Q_INVOKABLE QStringList desktopFolderApps(const QString& folderId) const;
    Q_INVOKABLE bool desktopHasApp(const QString& desktopFile) const;

    Q_INVOKABLE QStringList dockApps() const;
    Q_INVOKABLE QVariantList desktopApps() const;
    Q_INVOKABLE QString iconForDesktopEntry(const QString& desktopEntry) const;

    Q_INVOKABLE void load();
    Q_INVOKABLE void save();

signals:
    void dockAppsChanged();
    void desktopAppsChanged();

private:
    QString storagePath() const;
    int dockIndexForDesktopFile(const QString& desktopFile) const;
    int desktopIndexForDesktopFile(const QString& desktopFile) const;
    int desktopFolderIndexForId(const QString& folderId) const;
    int desktopFolderIndexForApp(const QString& desktopFile) const;
    QString normalizedDesktopFile(const QString& desktopFile) const;

    QList<Item> m_items;
};

#endif // HOMESCREENAPPMODEL_H
