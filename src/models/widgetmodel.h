/*
 * SPDX-FileCopyrightText: 2026 Nemo Mobile contributors
 * SPDX-License-Identifier: BSD-3-Clause
 */

#ifndef WIDGETMODEL_H
#define WIDGETMODEL_H

#include <QAbstractListModel>
#include <QQmlParserStatus>
#include <QUrl>

// The widgets of the lock screen and the feed page. A package installs a widget into
// /usr/share/glacier-home/widgets/ID/ (widget.json and Widget.qml); see doc/widgets.md.
class WidgetModel : public QAbstractListModel, public QQmlParserStatus {
    Q_OBJECT
    Q_INTERFACES(QQmlParserStatus)
    Q_PROPERTY(QString path READ path WRITE setPath NOTIFY pathChanged)
    Q_PROPERTY(QString place READ place WRITE setPlace NOTIFY placeChanged)
    Q_PROPERTY(QVariant order READ order WRITE setOrder NOTIFY orderChanged)
    Q_PROPERTY(int limit READ limit WRITE setLimit NOTIFY limitChanged)
    Q_PROPERTY(int count READ rowCount NOTIFY countChanged)

public:
    enum Roles {
        WidgetIdRole = Qt::UserRole,
        NameRole,
        IconRole,
        SourceRole,
        PrivateDataRole
    };

    explicit WidgetModel(QObject* parent = nullptr);

    int rowCount(const QModelIndex& parent = QModelIndex()) const override;
    QVariant data(const QModelIndex& index, int role) const override;
    QHash<int, QByteArray> roleNames() const override;

    void classBegin() override;
    void componentComplete() override;

    QString path() const { return m_path; }
    void setPath(const QString& path);
    QString place() const { return m_place; }
    void setPlace(const QString& place);
    QVariant order() const { return m_order; }
    void setOrder(const QVariant& order);
    int limit() const { return m_limit; }
    void setLimit(int limit);

    Q_INVOKABLE void reload();

signals:
    void pathChanged();
    void placeChanged();
    void orderChanged();
    void limitChanged();
    void countChanged();

private:
    struct Widget {
        QString id;
        QString name;
        QString icon;
        QUrl source;
        bool privateData;
    };

    bool readWidget(const QString& id, Widget& widget) const;

    QList<Widget> m_widgets;
    QString m_path;
    QString m_place;
    QVariant m_order;
    int m_limit;
    bool m_complete;
};

#endif // WIDGETMODEL_H
