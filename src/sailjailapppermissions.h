// SPDX-License-Identifier: BSD-3-Clause
#ifndef SAILJAILAPPPERMISSIONS_H
#define SAILJAILAPPPERMISSIONS_H

#include <QDBusConnection>
#include <QDBusMessage>
#include <QObject>
#include <QStringList>

#include <functional>

/*
 * The sailjail state of one app as sailjaild keeps it for the session user: the permissions its profile requests,
 * the ones the user granted and whether it may start. Changes need root or the group privileged in sailjaild.
 */
class SailjailAppPermissions : public QObject {
    Q_OBJECT
    // The desktop file name without ".desktop", as lipstick asks sailjaild
    Q_PROPERTY(QString application READ application WRITE setApplication NOTIFY applicationChanged)
    Q_PROPERTY(QString mode READ mode NOTIFY appInfoChanged)
    Q_PROPERTY(bool sandboxed READ sandboxed NOTIFY appInfoChanged)
    Q_PROPERTY(QStringList requested READ requested NOTIFY appInfoChanged)
    Q_PROPERTY(QStringList granted READ granted NOTIFY grantedChanged)
    Q_PROPERTY(int launchAllowed READ launchAllowed NOTIFY launchAllowedChanged)
    Q_PROPERTY(QString errorText READ errorText NOTIFY errorTextChanged)

public:
    // The values of GetLaunchAllowed and SetLaunchAllowed (app_allowed_t of sailjaild)
    enum LaunchAllowed {
        LaunchUnset = 0,
        LaunchAlways = 1,
        LaunchNever = 2
    };
    Q_ENUM(LaunchAllowed)

    explicit SailjailAppPermissions(QObject* parent = nullptr);
    SailjailAppPermissions(const QDBusConnection& bus, uint userId, QObject* parent = nullptr);

    QString application() const;
    void setApplication(const QString& application);
    QString mode() const;
    bool sandboxed() const;
    QStringList requested() const;
    QStringList granted() const;
    int launchAllowed() const;
    QString errorText() const;

    Q_INVOKABLE void refresh();
    Q_INVOKABLE void setGranted(const QString& permission, bool granted);
    Q_INVOKABLE void setLaunchAllowed(int allowed);
    // sailjaild shows the permission prompt again on the next start of the app
    Q_INVOKABLE void askAgain();

signals:
    void applicationChanged();
    void appInfoChanged();
    void grantedChanged();
    void launchAllowedChanged();
    void errorTextChanged();

private:
    void call(const QString& method, const QVariantList& arguments,
        const std::function<void(const QDBusMessage&)>& onReply);
    void setErrorText(const QString& errorText);

    QDBusConnection m_bus;
    uint m_userId;
    QString m_application;
    QString m_mode;
    QStringList m_requested;
    QStringList m_granted;
    int m_launchAllowed;
    QString m_errorText;
};

#endif // SAILJAILAPPPERMISSIONS_H
