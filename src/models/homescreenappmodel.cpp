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

#include "homescreenappmodel.h"

#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QJsonValue>
#include <QSettings>
#include <QStandardPaths>
#include <QUuid>

HomescreenAppModel::HomescreenAppModel(QObject* parent)
    : QAbstractListModel(parent)
{
    load();
}

int HomescreenAppModel::rowCount(const QModelIndex& parent) const
{
    if (parent.isValid()) {
        return 0;
    }
    return m_items.count();
}

QVariant HomescreenAppModel::data(const QModelIndex& index, int role) const
{
    if (!index.isValid() || index.row() < 0 || index.row() >= m_items.count()) {
        return QVariant();
    }

    const Item& item = m_items.at(index.row());
    if (role == DesktopFileRole) {
        return item.desktopFile;
    }
    if (role == LocationRole) {
        return item.location;
    }
    if (role == GridXRole) {
        return item.gridX;
    }
    if (role == GridYRole) {
        return item.gridY;
    }
    if (role == PageRole) {
        return item.page;
    }
    if (role == ItemTypeRole) {
        return item.itemType;
    }
    if (role == WidgetSourceRole) {
        return item.widgetSource;
    }
    if (role == WidthCellsRole) {
        return item.widthCells;
    }
    if (role == HeightCellsRole) {
        return item.heightCells;
    }
    if (role == FolderIdRole) {
        return item.folderId;
    }
    if (role == FolderNameRole) {
        return item.folderName;
    }
    if (role == FolderColorRole) {
        return item.folderColor;
    }
    if (role == FolderAppsRole) {
        return item.folderApps;
    }

    return QVariant();
}

QHash<int, QByteArray> HomescreenAppModel::roleNames() const
{
    QHash<int, QByteArray> roles;
    roles[DesktopFileRole] = "desktopFile";
    roles[LocationRole] = "location";
    roles[GridXRole] = "gridX";
    roles[GridYRole] = "gridY";
    roles[PageRole] = "page";
    roles[ItemTypeRole] = "itemType";
    roles[WidgetSourceRole] = "widgetSource";
    roles[WidthCellsRole] = "widthCells";
    roles[HeightCellsRole] = "heightCells";
    roles[FolderIdRole] = "folderId";
    roles[FolderNameRole] = "folderName";
    roles[FolderColorRole] = "folderColor";
    roles[FolderAppsRole] = "folderApps";
    return roles;
}

QString HomescreenAppModel::normalizedDesktopFile(const QString& desktopFile) const
{
    return QFileInfo(desktopFile).fileName();
}

void HomescreenAppModel::addDockApp(const QString& desktopFile)
{
    const QString name = normalizedDesktopFile(desktopFile);
    if (name.isEmpty()) {
        return;
    }
    if (dockIndexForDesktopFile(name) != -1) {
        return;
    }

    Item item;
    item.desktopFile = name;
    item.location = QStringLiteral("dock");
    item.gridX = -1;
    item.gridY = -1;
    item.page = 0;
    item.itemType = QStringLiteral("app");
    item.widgetSource = QString();
    item.widthCells = 1;
    item.heightCells = 1;

    const int row = m_items.count();
    beginInsertRows(QModelIndex(), row, row);
    m_items.append(item);
    endInsertRows();
    save();
}

void HomescreenAppModel::removeDockApp(const QString& desktopFile)
{
    const QString name = normalizedDesktopFile(desktopFile);
    const int row = dockIndexForDesktopFile(name);
    if (row < 0) {
        return;
    }

    beginRemoveRows(QModelIndex(), row, row);
    m_items.removeAt(row);
    endRemoveRows();
    save();
}

void HomescreenAppModel::moveDockApp(int fromIndex, int toIndex)
{
    QStringList dock = dockApps();
    if (fromIndex < 0 || toIndex < 0 || fromIndex >= dock.count() || toIndex >= dock.count() || fromIndex == toIndex) {
        return;
    }

    QList<Item> dockItems;
    QList<Item> desktopItems;
    for (int i = 0; i < m_items.count(); ++i) {
        if (m_items.at(i).location == QLatin1String("dock")) {
            dockItems.append(m_items.at(i));
        } else {
            desktopItems.append(m_items.at(i));
        }
    }

    Item moved = dockItems.takeAt(fromIndex);
    dockItems.insert(toIndex, moved);

    beginResetModel();
    m_items.clear();
    m_items.append(dockItems);
    m_items.append(desktopItems);
    endResetModel();
    save();
}

void HomescreenAppModel::addDesktopApp(const QString& desktopFile, int gridX, int gridY, int page)
{
    const QString name = normalizedDesktopFile(desktopFile);
    if (name.isEmpty()) {
        return;
    }

    const int existing = desktopIndexForDesktopFile(name);
    if (existing != -1) {
        m_items[existing].gridX = gridX;
        m_items[existing].gridY = gridY;
        m_items[existing].page = page;
        const QModelIndex idx = index(existing, 0);
        emit dataChanged(idx, idx, { GridXRole, GridYRole, PageRole });
        save();
        return;
    }

    Item item;
    item.desktopFile = name;
    item.location = QStringLiteral("desktop");
    item.gridX = gridX;
    item.gridY = gridY;
    item.page = page;
    item.itemType = QStringLiteral("app");
    item.widgetSource = QString();
    item.widthCells = 1;
    item.heightCells = 1;

    const int row = m_items.count();
    beginInsertRows(QModelIndex(), row, row);
    m_items.append(item);
    endInsertRows();
    save();
}

void HomescreenAppModel::removeDesktopApp(const QString& desktopFile)
{
    const QString name = normalizedDesktopFile(desktopFile);
    const int row = desktopIndexForDesktopFile(name);
    if (row < 0) {
        return;
    }

    beginRemoveRows(QModelIndex(), row, row);
    m_items.removeAt(row);
    endRemoveRows();
    save();
}

void HomescreenAppModel::moveDesktopApp(const QString& desktopFile, int gridX, int gridY, int page)
{
    const QString name = normalizedDesktopFile(desktopFile);
    const int row = desktopIndexForDesktopFile(name);
    if (row < 0) {
        addDesktopApp(name, gridX, gridY, page);
        return;
    }

    m_items[row].gridX = gridX;
    m_items[row].gridY = gridY;
    m_items[row].page = page;
    const QModelIndex idx = index(row, 0);
    emit dataChanged(idx, idx, { GridXRole, GridYRole, PageRole });
    save();
}

void HomescreenAppModel::addDesktopWidget(const QString& widgetSource, int gridX, int gridY, int page, int widthCells, int heightCells)
{
    if (widgetSource.isEmpty()) {
        return;
    }

    int width = widthCells;
    int height = heightCells;
    if (width < 1) {
        width = 1;
    }
    if (width > 3) {
        width = 3;
    }
    if (height < 1) {
        height = 1;
    }
    if (height > 2) {
        height = 2;
    }

    Item item;
    item.desktopFile = QString();
    item.location = QStringLiteral("desktop");
    item.gridX = gridX;
    item.gridY = gridY;
    item.page = page;
    item.itemType = QStringLiteral("widget");
    item.widgetSource = widgetSource;
    item.widthCells = width;
    item.heightCells = height;

    const int row = m_items.count();
    beginInsertRows(QModelIndex(), row, row);
    m_items.append(item);
    endInsertRows();
    save();
}

void HomescreenAppModel::removeDesktopWidget(const QString& widgetSource, int gridX, int gridY, int page)
{
    for (int i = 0; i < m_items.count(); ++i) {
        const Item& item = m_items.at(i);
        if (item.location == QLatin1String("desktop")
            && item.itemType == QLatin1String("widget")
            && item.widgetSource == widgetSource
            && item.gridX == gridX
            && item.gridY == gridY
            && item.page == page) {
            beginRemoveRows(QModelIndex(), i, i);
            m_items.removeAt(i);
            endRemoveRows();
            save();
            return;
        }
    }
}

int HomescreenAppModel::desktopFolderIndexForId(const QString& folderId) const
{
    for (int i = 0; i < m_items.count(); ++i) {
        const Item& item = m_items.at(i);
        if (item.location == QLatin1String("desktop") && item.itemType == QLatin1String("folder") && item.folderId == folderId) {
            return i;
        }
    }
    return -1;
}

int HomescreenAppModel::desktopFolderIndexForApp(const QString& desktopFile) const
{
    const QString name = normalizedDesktopFile(desktopFile);
    for (int i = 0; i < m_items.count(); ++i) {
        const Item& item = m_items.at(i);
        if (item.location == QLatin1String("desktop") && item.itemType == QLatin1String("folder") && item.folderApps.contains(name)) {
            return i;
        }
    }
    return -1;
}

bool HomescreenAppModel::desktopHasApp(const QString& desktopFile) const
{
    const QString name = normalizedDesktopFile(desktopFile);
    if (desktopIndexForDesktopFile(name) != -1) {
        return true;
    }
    return desktopFolderIndexForApp(name) != -1;
}

QStringList HomescreenAppModel::desktopFolderApps(const QString& folderId) const
{
    const int row = desktopFolderIndexForId(folderId);
    if (row < 0) {
        return QStringList();
    }
    return m_items.at(row).folderApps;
}

void HomescreenAppModel::createDesktopFolder(const QString& appA, const QString& appB, int gridX, int gridY, int page, const QString& name, const QString& color)
{
    const QString first = normalizedDesktopFile(appA);
    const QString second = normalizedDesktopFile(appB);
    if (first.isEmpty() || second.isEmpty() || first == second) {
        return;
    }

    const int rowA = desktopIndexForDesktopFile(first);
    const int rowB = desktopIndexForDesktopFile(second);
    if (rowA < 0 || rowB < 0 || rowA == rowB) {
        return;
    }

    Item folder;
    folder.desktopFile = QString();
    folder.location = QStringLiteral("desktop");
    folder.gridX = gridX;
    folder.gridY = gridY;
    folder.page = page;
    folder.itemType = QStringLiteral("folder");
    folder.widgetSource = QString();
    folder.widthCells = 1;
    folder.heightCells = 1;
    folder.folderId = QUuid::createUuid().toString(QUuid::WithoutBraces);
    folder.folderName = name.isEmpty() ? QStringLiteral("Folder") : name;
    folder.folderColor = color.isEmpty() ? QStringLiteral("#4f8cff") : color;
    folder.folderApps = QStringList() << first << second;

    const int removeFirst = qMax(rowA, rowB);
    const int removeSecond = qMin(rowA, rowB);

    beginResetModel();
    m_items.removeAt(removeFirst);
    m_items.removeAt(removeSecond);
    m_items.append(folder);
    endResetModel();
    save();
}

void HomescreenAppModel::addAppToDesktopFolder(const QString& folderId, const QString& desktopFile)
{
    const int folderRow = desktopFolderIndexForId(folderId);
    const QString name = normalizedDesktopFile(desktopFile);
    if (folderRow < 0 || name.isEmpty()) {
        return;
    }
    if (m_items.at(folderRow).folderApps.contains(name)) {
        return;
    }

    const int appRow = desktopIndexForDesktopFile(name);
    beginResetModel();
    if (appRow >= 0) {
        m_items.removeAt(appRow);
    }
    const int updatedFolderRow = desktopFolderIndexForId(folderId);
    if (updatedFolderRow >= 0) {
        m_items[updatedFolderRow].folderApps.append(name);
    }
    endResetModel();
    save();
}

void HomescreenAppModel::removeAppFromDesktopFolder(const QString& folderId, const QString& desktopFile)
{
    const int folderRow = desktopFolderIndexForId(folderId);
    const QString name = normalizedDesktopFile(desktopFile);
    if (folderRow < 0 || name.isEmpty()) {
        return;
    }

    Item folder = m_items.at(folderRow);
    if (!folder.folderApps.contains(name)) {
        return;
    }
    folder.folderApps.removeAll(name);

    beginResetModel();
    m_items.removeAt(folderRow);
    if (folder.folderApps.isEmpty()) {
        // drop empty folder
    } else if (folder.folderApps.count() == 1) {
        Item app;
        app.desktopFile = folder.folderApps.first();
        app.location = QStringLiteral("desktop");
        app.gridX = folder.gridX;
        app.gridY = folder.gridY;
        app.page = folder.page;
        app.itemType = QStringLiteral("app");
        app.widgetSource = QString();
        app.widthCells = 1;
        app.heightCells = 1;
        m_items.append(app);
    } else {
        folder.widthCells = 1;
        folder.heightCells = 1;
        m_items.append(folder);
    }
    endResetModel();
    save();
}

// The apps of desktopFiles first, in their order; the other apps of the folder (not shown, e.g. not installed) after
void HomescreenAppModel::setDesktopFolderOrder(const QString& folderId, const QStringList& desktopFiles)
{
    const int row = desktopFolderIndexForId(folderId);
    if (row < 0) {
        return;
    }
    const QStringList oldApps = m_items.at(row).folderApps;
    QStringList apps;
    for (const QString& desktopFile : desktopFiles) {
        const QString name = normalizedDesktopFile(desktopFile);
        if (oldApps.contains(name) && !apps.contains(name)) {
            apps.append(name);
        }
    }
    for (const QString& name : oldApps) {
        if (!apps.contains(name)) {
            apps.append(name);
        }
    }
    if (apps == oldApps) {
        return;
    }
    m_items[row].folderApps = apps;
    const QModelIndex idx = index(row, 0);
    emit dataChanged(idx, idx, { FolderAppsRole });
    save();
}

void HomescreenAppModel::renameDesktopFolder(const QString& folderId, const QString& name)
{
    const int row = desktopFolderIndexForId(folderId);
    if (row < 0) {
        return;
    }
    const QString trimmed = name.trimmed();
    if (trimmed.isEmpty() || m_items.at(row).folderName == trimmed) {
        return;
    }
    m_items[row].folderName = trimmed;
    const QModelIndex idx = index(row, 0);
    emit dataChanged(idx, idx, { FolderNameRole });
    save();
}

void HomescreenAppModel::setDesktopFolderColor(const QString& folderId, const QString& color)
{
    const int row = desktopFolderIndexForId(folderId);
    if (row < 0 || color.isEmpty()) {
        return;
    }
    if (m_items.at(row).folderColor == color) {
        return;
    }
    m_items[row].folderColor = color;
    const QModelIndex idx = index(row, 0);
    emit dataChanged(idx, idx, { FolderColorRole });
    save();
}

void HomescreenAppModel::deleteDesktopFolder(const QString& folderId)
{
    const int row = desktopFolderIndexForId(folderId);
    if (row < 0) {
        return;
    }

    Item folder = m_items.at(row);
    beginResetModel();
    m_items.removeAt(row);
    for (int i = 0; i < folder.folderApps.count(); ++i) {
        Item app;
        app.desktopFile = folder.folderApps.at(i);
        app.location = QStringLiteral("desktop");
        app.gridX = folder.gridX;
        app.gridY = folder.gridY + i;
        app.page = folder.page;
        app.itemType = QStringLiteral("app");
        app.widgetSource = QString();
        app.widthCells = 1;
        app.heightCells = 1;
        m_items.append(app);
    }
    endResetModel();
    save();
}

void HomescreenAppModel::moveDesktopFolder(const QString& folderId, int gridX, int gridY, int page)
{
    const int row = desktopFolderIndexForId(folderId);
    if (row < 0) {
        return;
    }
    m_items[row].gridX = gridX;
    m_items[row].gridY = gridY;
    m_items[row].page = page;
    const QModelIndex idx = index(row, 0);
    emit dataChanged(idx, idx, { GridXRole, GridYRole, PageRole });
    save();
}

QStringList HomescreenAppModel::dockApps() const
{
    QStringList result;
    for (int i = 0; i < m_items.count(); ++i) {
        if (m_items.at(i).location == QLatin1String("dock")) {
            result.append(m_items.at(i).desktopFile);
        }
    }
    return result;
}

QVariantList HomescreenAppModel::desktopApps() const
{
    QVariantList result;
    for (int i = 0; i < m_items.count(); ++i) {
        const Item& item = m_items.at(i);
        if (item.location == QLatin1String("desktop")) {
            QVariantMap map;
            map.insert(QStringLiteral("desktopFile"), item.desktopFile);
            map.insert(QStringLiteral("gridX"), item.gridX);
            map.insert(QStringLiteral("gridY"), item.gridY);
            map.insert(QStringLiteral("page"), item.page);
            map.insert(QStringLiteral("itemType"), item.itemType);
            map.insert(QStringLiteral("widgetSource"), item.widgetSource);
            map.insert(QStringLiteral("widthCells"), item.widthCells);
            map.insert(QStringLiteral("heightCells"), item.heightCells);
            map.insert(QStringLiteral("folderId"), item.folderId);
            map.insert(QStringLiteral("folderName"), item.folderName);
            map.insert(QStringLiteral("folderColor"), item.folderColor);
            map.insert(QStringLiteral("folderApps"), item.folderApps);
            result.append(map);
        }
    }
    return result;
}

QString HomescreenAppModel::storagePath() const
{
    const QString dir = QStandardPaths::writableLocation(QStandardPaths::ConfigLocation) + QStringLiteral("/glacier-home");
    QDir().mkpath(dir);
    return dir + QStringLiteral("/homescreen.json");
}

int HomescreenAppModel::dockIndexForDesktopFile(const QString& desktopFile) const
{
    const QString name = normalizedDesktopFile(desktopFile);
    for (int i = 0; i < m_items.count(); ++i) {
        if (m_items.at(i).location == QLatin1String("dock") && m_items.at(i).desktopFile == name) {
            return i;
        }
    }
    return -1;
}

int HomescreenAppModel::desktopIndexForDesktopFile(const QString& desktopFile) const
{
    const QString name = normalizedDesktopFile(desktopFile);
    for (int i = 0; i < m_items.count(); ++i) {
        const Item& item = m_items.at(i);
        if (item.location == QLatin1String("desktop") && item.itemType == QLatin1String("app") && item.desktopFile == name) {
            return i;
        }
    }
    return -1;
}

void HomescreenAppModel::load()
{
    beginResetModel();
    m_items.clear();

    QFile file(storagePath());
    if (file.exists() && file.open(QIODevice::ReadOnly)) {
        const QJsonDocument doc = QJsonDocument::fromJson(file.readAll());
        file.close();
        if (doc.isArray()) {
            const QJsonArray array = doc.array();
            for (int i = 0; i < array.count(); ++i) {
                const QJsonObject obj = array.at(i).toObject();
                Item item;
                item.desktopFile = obj.value(QStringLiteral("desktopFile")).toString();
                item.location = obj.value(QStringLiteral("location")).toString();
                item.gridX = obj.value(QStringLiteral("gridX")).toInt(-1);
                item.gridY = obj.value(QStringLiteral("gridY")).toInt(-1);
                item.page = obj.value(QStringLiteral("page")).toInt(0);
                item.itemType = obj.value(QStringLiteral("itemType")).toString(QStringLiteral("app"));
                item.widgetSource = obj.value(QStringLiteral("widgetSource")).toString();
                item.widthCells = obj.value(QStringLiteral("widthCells")).toInt(1);
                item.heightCells = obj.value(QStringLiteral("heightCells")).toInt(1);
                item.folderId = obj.value(QStringLiteral("folderId")).toString();
                item.folderName = obj.value(QStringLiteral("folderName")).toString();
                item.folderColor = obj.value(QStringLiteral("folderColor")).toString();

                const QJsonArray apps = obj.value(QStringLiteral("folderApps")).toArray();
                for (int j = 0; j < apps.count(); ++j) {
                    const QString appName = normalizedDesktopFile(apps.at(j).toString());
                    if (!appName.isEmpty() && !item.folderApps.contains(appName)) {
                        item.folderApps.append(appName);
                    }
                }

                if (item.widthCells < 1) {
                    item.widthCells = 1;
                }
                if (item.widthCells > 3) {
                    item.widthCells = 3;
                }
                if (item.heightCells < 1) {
                    item.heightCells = 1;
                }
                if (item.heightCells > 2) {
                    item.heightCells = 2;
                }

                if (item.itemType == QLatin1String("widget")) {
                    if (!item.widgetSource.isEmpty() && !item.location.isEmpty()) {
                        m_items.append(item);
                    }
                } else if (item.itemType == QLatin1String("folder")) {
                    if (item.folderId.isEmpty()) {
                        item.folderId = QUuid::createUuid().toString(QUuid::WithoutBraces);
                    }
                    if (item.folderName.isEmpty()) {
                        item.folderName = QStringLiteral("Folder");
                    }
                    if (item.folderColor.isEmpty()) {
                        item.folderColor = QStringLiteral("#4f8cff");
                    }
                    if (!item.location.isEmpty() && item.folderApps.count() >= 2) {
                        m_items.append(item);
                    }
                } else {
                    if (!item.desktopFile.isEmpty() && !item.location.isEmpty()) {
                        m_items.append(item);
                    }
                }
            }
        }
    }

    bool needsSave = false;
    if (m_items.isEmpty()) {
        const QStringList defaults = QStringList()
            << QStringLiteral("glacier-dialer.desktop")
            << QStringLiteral("glacier-messages.desktop")
            << QStringLiteral("glacier-browser.desktop")
            << QStringLiteral("glacier-camera.desktop");
        for (int i = 0; i < defaults.count(); ++i) {
            Item item;
            item.desktopFile = defaults.at(i);
            item.location = QStringLiteral("dock");
            item.gridX = -1;
            item.gridY = -1;
            item.page = 0;
            item.itemType = QStringLiteral("app");
            item.widgetSource = QString();
            item.widthCells = 1;
            item.heightCells = 1;
            m_items.append(item);
        }
        needsSave = true;
    }

    endResetModel();
    emit dockAppsChanged();
    emit desktopAppsChanged();
    if (needsSave) {
        save();
    }
}

void HomescreenAppModel::save()
{
    QJsonArray array;
    for (int i = 0; i < m_items.count(); ++i) {
        const Item& item = m_items.at(i);
        QJsonObject obj;
        obj.insert(QStringLiteral("desktopFile"), item.desktopFile);
        obj.insert(QStringLiteral("location"), item.location);
        obj.insert(QStringLiteral("gridX"), item.gridX);
        obj.insert(QStringLiteral("gridY"), item.gridY);
        obj.insert(QStringLiteral("page"), item.page);
        obj.insert(QStringLiteral("itemType"), item.itemType);
        obj.insert(QStringLiteral("widgetSource"), item.widgetSource);
        obj.insert(QStringLiteral("widthCells"), item.widthCells);
        obj.insert(QStringLiteral("heightCells"), item.heightCells);
        obj.insert(QStringLiteral("folderId"), item.folderId);
        obj.insert(QStringLiteral("folderName"), item.folderName);
        obj.insert(QStringLiteral("folderColor"), item.folderColor);

        QJsonArray apps;
        for (int j = 0; j < item.folderApps.count(); ++j) {
            apps.append(item.folderApps.at(j));
        }
        obj.insert(QStringLiteral("folderApps"), apps);
        array.append(obj);
    }

    QFile file(storagePath());
    if (file.open(QIODevice::WriteOnly | QIODevice::Truncate)) {
        file.write(QJsonDocument(array).toJson(QJsonDocument::Indented));
        file.close();
    }

    emit dockAppsChanged();
    emit desktopAppsChanged();
}

QString HomescreenAppModel::iconForDesktopEntry(const QString& desktopEntry) const
{
    if (desktopEntry.isEmpty()) {
        return QString();
    }

    QString name = desktopEntry;
    if (!name.endsWith(QStringLiteral(".desktop"))) {
        name += QStringLiteral(".desktop");
    }

    const QStringList dirs = QStringList()
        << QStringLiteral("/usr/share/applications")
        << QStringLiteral("/usr/local/share/applications")
        << QStandardPaths::writableLocation(QStandardPaths::ApplicationsLocation);

    for (const QString& dir : dirs) {
        const QString path = dir + QLatin1Char('/') + name;
        if (QFile::exists(path)) {
            QSettings settings(path, QSettings::IniFormat);
            settings.beginGroup(QStringLiteral("Desktop Entry"));
            const QString icon = settings.value(QStringLiteral("Icon")).toString();
            settings.endGroup();
            if (!icon.isEmpty()) {
                return icon;
            }
        }
    }

    const QString needle = desktopEntry.toLower();
    const QString needleNorm = QString(needle).replace(QLatin1Char(' '), QLatin1Char('-'));
    for (const QString& dir : dirs) {
        QDir d(dir);
        const QStringList files = d.entryList(QStringList() << QStringLiteral("*.desktop"), QDir::Files);
        for (const QString& fileName : files) {
            const QString lower = fileName.toLower();
            if (!lower.contains(needle) && !lower.contains(needleNorm)) {
                continue;
            }
            QSettings settings(d.absoluteFilePath(fileName), QSettings::IniFormat);
            settings.beginGroup(QStringLiteral("Desktop Entry"));
            const QString icon = settings.value(QStringLiteral("Icon")).toString();
            settings.endGroup();
            if (!icon.isEmpty()) {
                return icon;
            }
        }
    }

    return QString();
}
