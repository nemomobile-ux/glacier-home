// SPDX-License-Identifier: BSD-3-Clause
#include "sailjailapppermissions.h"

#include <QDBusArgument>
#include <QDBusPendingCallWatcher>
#include <QVariantMap>

#include <unistd.h>

namespace {
const QString SailjailService = QStringLiteral("org.sailfishos.sailjaild1");
const QString SailjailPath = QStringLiteral("/org/sailfishos/sailjaild1");
const QString SailjailInterface = QStringLiteral("org.sailfishos.sailjaild1");
const QString SailjailModeNone = QStringLiteral("None");
}

SailjailAppPermissions::SailjailAppPermissions(QObject* parent)
    : SailjailAppPermissions(QDBusConnection::systemBus(), getuid(), parent)
{
}

SailjailAppPermissions::SailjailAppPermissions(const QDBusConnection& bus, uint userId, QObject* parent)
    : QObject(parent)
    , m_bus(bus)
    , m_userId(userId)
    , m_launchAllowed(LaunchUnset)
{
}

QString SailjailAppPermissions::application() const
{
    return m_application;
}

void SailjailAppPermissions::setApplication(const QString& application)
{
    if (application == m_application) {
        return;
    }
    m_application = application;
    m_mode.clear();
    m_requested.clear();
    m_granted.clear();
    m_launchAllowed = LaunchUnset;
    emit applicationChanged();
    emit appInfoChanged();
    emit grantedChanged();
    emit launchAllowedChanged();
    setErrorText(QString());
    refresh();
}

QString SailjailAppPermissions::mode() const
{
    return m_mode;
}

bool SailjailAppPermissions::sandboxed() const
{
    return !m_mode.isEmpty() && m_mode != SailjailModeNone;
}

QStringList SailjailAppPermissions::requested() const
{
    return m_requested;
}

QStringList SailjailAppPermissions::granted() const
{
    return m_granted;
}

int SailjailAppPermissions::launchAllowed() const
{
    return m_launchAllowed;
}

QString SailjailAppPermissions::errorText() const
{
    return m_errorText;
}

void SailjailAppPermissions::refresh()
{
    if (m_application.isEmpty()) {
        return;
    }

    call(QStringLiteral("GetAppInfo"), { m_application }, [this](const QDBusMessage& reply) {
        const QVariantMap info = qdbus_cast<QVariantMap>(reply.arguments().value(0));
        m_mode = info.value(QStringLiteral("Mode")).toString();
        const QVariant permissions = info.value(QStringLiteral("Permissions"));
        if (permissions.canConvert<QDBusArgument>()) {
            m_requested = qdbus_cast<QStringList>(permissions);
        } else {
            m_requested = permissions.toStringList();
        }
        emit appInfoChanged();
    });

    call(QStringLiteral("GetGrantedPermissions"), { m_userId, m_application }, [this](const QDBusMessage& reply) {
        m_granted = reply.arguments().value(0).toStringList();
        emit grantedChanged();
    });

    call(QStringLiteral("GetLaunchAllowed"), { m_userId, m_application }, [this](const QDBusMessage& reply) {
        m_launchAllowed = reply.arguments().value(0).toInt();
        emit launchAllowedChanged();
    });
}

void SailjailAppPermissions::setGranted(const QString& permission, bool granted)
{
    QStringList permissions = m_granted;
    permissions.removeAll(permission);
    if (granted) {
        permissions.append(permission);
    }
    setErrorText(QString());
    call(QStringLiteral("SetGrantedPermissions"), { m_userId, m_application, permissions },
        [this](const QDBusMessage&) { refresh(); });
}

void SailjailAppPermissions::setLaunchAllowed(int allowed)
{
    setErrorText(QString());
    call(QStringLiteral("SetLaunchAllowed"), { m_userId, m_application, allowed },
        [this](const QDBusMessage&) { refresh(); });
}

void SailjailAppPermissions::askAgain()
{
    setLaunchAllowed(LaunchUnset);
}

void SailjailAppPermissions::call(const QString& method, const QVariantList& arguments,
    const std::function<void(const QDBusMessage&)>& onReply)
{
    QDBusMessage message = QDBusMessage::createMethodCall(SailjailService, SailjailPath, SailjailInterface, method);
    message.setArguments(arguments);
    QDBusPendingCallWatcher* watcher = new QDBusPendingCallWatcher(m_bus.asyncCall(message), this);
    const QString application = m_application;
    connect(watcher, &QDBusPendingCallWatcher::finished, this,
        [this, watcher, application, onReply]() {
            watcher->deleteLater();
            // A reply for the app shown before
            if (application != m_application) {
                return;
            }
            const QDBusMessage reply = watcher->reply();
            if (reply.type() == QDBusMessage::ErrorMessage) {
                if (reply.errorName() == QStringLiteral("org.freedesktop.DBus.Error.AccessDenied")) {
                    setErrorText(tr("Only an administrator can change the permissions of apps"));
                } else {
                    setErrorText(reply.errorMessage());
                }
                return;
            }
            onReply(reply);
        });
}

void SailjailAppPermissions::setErrorText(const QString& errorText)
{
    if (errorText == m_errorText) {
        return;
    }
    m_errorText = errorText;
    emit errorTextChanged();
}
