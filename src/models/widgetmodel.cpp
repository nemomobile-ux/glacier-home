/*
 * SPDX-FileCopyrightText: 2026 Nemo Mobile contributors
 * SPDX-License-Identifier: BSD-3-Clause
 */

#include "widgetmodel.h"
#include "logging.h"

#include <QDir>
#include <QFile>
#include <QJSValue>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>

WidgetModel::WidgetModel(QObject* parent)
    : QAbstractListModel(parent)
    , m_path("/usr/share/glacier-home/widgets")
    , m_limit(0)
    , m_complete(false)
{
}

int WidgetModel::rowCount(const QModelIndex& parent) const
{
    if (parent.isValid()) {
        return 0;
    }
    return m_widgets.size();
}

QVariant WidgetModel::data(const QModelIndex& index, int role) const
{
    if (!index.isValid() || index.row() >= m_widgets.size()) {
        return QVariant();
    }

    const Widget& widget = m_widgets.at(index.row());
    switch (role) {
    case WidgetIdRole:
        return widget.id;
    case NameRole:
        return widget.name;
    case IconRole:
        return widget.icon;
    case SourceRole:
        return widget.source;
    case PrivateDataRole:
        return widget.privateData;
    default:
        return QVariant();
    }
}

QHash<int, QByteArray> WidgetModel::roleNames() const
{
    QHash<int, QByteArray> roles;
    roles.insert(WidgetIdRole, "widgetId");
    roles.insert(NameRole, "name");
    roles.insert(IconRole, "icon");
    roles.insert(SourceRole, "widgetSource");
    roles.insert(PrivateDataRole, "privateData");
    return roles;
}

void WidgetModel::classBegin()
{
}

void WidgetModel::componentComplete()
{
    m_complete = true;
    reload();
}

void WidgetModel::setPath(const QString& path)
{
    if (path != m_path) {
        m_path = path;
        emit pathChanged();
        reload();
    }
}

void WidgetModel::setPlace(const QString& place)
{
    if (place != m_place) {
        m_place = place;
        emit placeChanged();
        reload();
    }
}

void WidgetModel::setOrder(const QVariant& order)
{
    // A JavaScript array comes as a QJSValue
    QVariant value = order;
    if (value.canConvert<QJSValue>()) {
        value = value.value<QJSValue>().toVariant();
    }
    if (value != m_order) {
        m_order = value;
        emit orderChanged();
        reload();
    }
}

void WidgetModel::setLimit(int limit)
{
    if (limit != m_limit) {
        m_limit = limit;
        emit limitChanged();
        reload();
    }
}

void WidgetModel::reload()
{
    if (!m_complete) {
        return;
    }

    // Without a configured order: every installed widget, sorted by its id
    QStringList ids;
    if (m_order.typeId() == QMetaType::QStringList || m_order.typeId() == QMetaType::QVariantList) {
        ids = m_order.toStringList();
    } else {
        ids = QDir(m_path).entryList(QDir::Dirs | QDir::NoDotAndDotDot, QDir::Name);
    }

    QList<Widget> widgets;
    for (const QString& id : ids) {
        if (m_limit > 0 && widgets.size() >= m_limit) {
            break;
        }
        Widget widget;
        if (readWidget(id, widget)) {
            widgets.append(widget);
        }
    }

    beginResetModel();
    m_widgets = widgets;
    endResetModel();
    emit countChanged();
}

bool WidgetModel::readWidget(const QString& id, Widget& widget) const
{
    // An id is a directory name, never a path
    if (id.isEmpty() || id.contains('/') || id.startsWith('.')) {
        return false;
    }

    QDir dir(m_path + "/" + id);
    QFile file(dir.filePath("widget.json"));
    if (!file.open(QIODevice::ReadOnly)) {
        qCDebug(lcGlacierHomeCoreLog) << "No widget" << id << "in" << m_path;
        return false;
    }

    QJsonParseError error;
    QJsonDocument document = QJsonDocument::fromJson(file.readAll(), &error);
    if (!document.isObject()) {
        qCWarning(lcGlacierHomeCoreLog) << "Widget" << id << "has a broken widget.json:" << error.errorString();
        return false;
    }
    QJsonObject json = document.object();

    if (!json.value("places").toArray().contains(m_place)) {
        return false;
    }

    QString source = dir.filePath("Widget.qml");
    if (!QFile::exists(source)) {
        qCWarning(lcGlacierHomeCoreLog) << "Widget" << id << "has no Widget.qml";
        return false;
    }

    widget.id = id;
    widget.name = json.value("name").toString(id);
    widget.icon = json.value("icon").toString();
    widget.source = QUrl::fromLocalFile(source);
    widget.privateData = json.value("privateData").toBool(false);
    return true;
}
