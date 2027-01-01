// SPDX-License-Identifier: BSD-3-Clause

#include <QDBusConnection>
#include <QDBusContext>
#include <QDBusError>
#include <QSignalSpy>
#include <QTest>
#include <QVariantMap>

#include "sailjailapppermissions.h"

namespace {
const uint UserId = 1000;
}

// sailjaild with one app, as the system bus of a phone shows it
class FakeSailjaild : public QObject, protected QDBusContext {
    Q_OBJECT
    Q_CLASSINFO("D-Bus Interface", "org.sailfishos.sailjaild1")

public:
    QString mode = QStringLiteral("Normal");
    QStringList permissions { "Internet", "Secrets", "WebView" };
    QStringList granted { "Internet", "WebView" };
    int allowed = 1;
    bool denyChanges = false;
    uint lastUserId = 0;

public slots:
    Q_SCRIPTABLE QVariantMap GetAppInfo(const QString& application)
    {
        if (application != QStringLiteral("harbour-sailhn")) {
            sendErrorReply(QDBusError::InvalidArgs, QStringLiteral("Invalid application name: ") + application);
            return QVariantMap();
        }
        QVariantMap info;
        info.insert(QStringLiteral("Id"), application);
        info.insert(QStringLiteral("Mode"), mode);
        // sailjaild leaves out an empty list
        if (!permissions.isEmpty()) {
            info.insert(QStringLiteral("Permissions"), permissions);
        }
        return info;
    }

    Q_SCRIPTABLE QStringList GetGrantedPermissions(uint userId, const QString&)
    {
        lastUserId = userId;
        return granted;
    }

    Q_SCRIPTABLE int GetLaunchAllowed(uint userId, const QString&)
    {
        lastUserId = userId;
        return allowed;
    }

    Q_SCRIPTABLE void SetGrantedPermissions(uint, const QString&, const QStringList& permissions)
    {
        if (denyChanges) {
            sendErrorReply(QDBusError::AccessDenied, QStringLiteral("not allowed to access SetGrantedPermissions"));
            return;
        }
        granted = permissions;
    }

    Q_SCRIPTABLE void SetLaunchAllowed(uint, const QString&, int launchAllowed)
    {
        if (denyChanges) {
            sendErrorReply(QDBusError::AccessDenied, QStringLiteral("not allowed to access SetLaunchAllowed"));
            return;
        }
        allowed = launchAllowed;
    }
};

class UtSailjailAppPermissions : public QObject {
    Q_OBJECT
private slots:
    void initTestCase();
    void init();
    void readsState();
    void compatibilityAndNone();
    void unknownApplication();
    void grantAndRevoke();
    void denyAndAskAgain();
    void changeRefused();

private:
    SailjailAppPermissions* create();

    FakeSailjaild m_daemon;
};

void UtSailjailAppPermissions::initTestCase()
{
    // Its own connection: the object under test calls it over the bus as lipstick calls sailjaild
    QDBusConnection daemonBus = QDBusConnection::connectToBus(QDBusConnection::SessionBus, QStringLiteral("daemon"));
    QVERIFY(daemonBus.isConnected());
    QVERIFY(daemonBus.registerService(QStringLiteral("org.sailfishos.sailjaild1")));
    QVERIFY(daemonBus.registerObject(QStringLiteral("/org/sailfishos/sailjaild1"), &m_daemon,
        QDBusConnection::ExportScriptableSlots));
}

void UtSailjailAppPermissions::init()
{
    m_daemon.mode = QStringLiteral("Normal");
    m_daemon.permissions = QStringList { "Internet", "Secrets", "WebView" };
    m_daemon.granted = QStringList { "Internet", "WebView" };
    m_daemon.allowed = SailjailAppPermissions::LaunchAlways;
    m_daemon.denyChanges = false;
}

SailjailAppPermissions* UtSailjailAppPermissions::create()
{
    SailjailAppPermissions* permissions = new SailjailAppPermissions(QDBusConnection::sessionBus(), UserId, this);
    permissions->setApplication(QStringLiteral("harbour-sailhn"));
    return permissions;
}

void UtSailjailAppPermissions::readsState()
{
    SailjailAppPermissions* permissions = create();
    QTRY_COMPARE(permissions->mode(), QStringLiteral("Normal"));
    QVERIFY(permissions->sandboxed());
    QCOMPARE(permissions->requested(), QStringList({ "Internet", "Secrets", "WebView" }));
    QTRY_COMPARE(permissions->granted(), QStringList({ "Internet", "WebView" }));
    QTRY_COMPARE(permissions->launchAllowed(), int(SailjailAppPermissions::LaunchAlways));
    QCOMPARE(m_daemon.lastUserId, UserId);
    QCOMPARE(permissions->errorText(), QString());
    delete permissions;
}

// Apps without an [X-Sailjail] section: the default profile sandboxes them or not
void UtSailjailAppPermissions::compatibilityAndNone()
{
    m_daemon.mode = QStringLiteral("Compatibility");
    SailjailAppPermissions* permissions = create();
    QTRY_COMPARE(permissions->mode(), QStringLiteral("Compatibility"));
    QVERIFY(permissions->sandboxed());
    delete permissions;

    m_daemon.mode = QStringLiteral("None");
    m_daemon.permissions.clear();
    permissions = create();
    QTRY_COMPARE(permissions->mode(), QStringLiteral("None"));
    QVERIFY(!permissions->sandboxed());
    QCOMPARE(permissions->requested(), QStringList());
    delete permissions;
}

void UtSailjailAppPermissions::unknownApplication()
{
    SailjailAppPermissions permissions(QDBusConnection::sessionBus(), UserId);
    permissions.setApplication(QStringLiteral("no-such-app"));
    QTRY_VERIFY(!permissions.errorText().isEmpty());
    QVERIFY(!permissions.sandboxed());
}

void UtSailjailAppPermissions::grantAndRevoke()
{
    SailjailAppPermissions* permissions = create();
    QTRY_COMPARE(permissions->granted().size(), 2);
    permissions->setGranted(QStringLiteral("Secrets"), true);
    QTRY_COMPARE(permissions->granted(), QStringList({ "Internet", "WebView", "Secrets" }));
    QCOMPARE(m_daemon.granted, QStringList({ "Internet", "WebView", "Secrets" }));
    permissions->setGranted(QStringLiteral("Internet"), false);
    QTRY_COMPARE(permissions->granted(), QStringList({ "WebView", "Secrets" }));
    delete permissions;
}

void UtSailjailAppPermissions::denyAndAskAgain()
{
    SailjailAppPermissions* permissions = create();
    QTRY_COMPARE(permissions->launchAllowed(), int(SailjailAppPermissions::LaunchAlways));
    permissions->setLaunchAllowed(SailjailAppPermissions::LaunchNever);
    QTRY_COMPARE(permissions->launchAllowed(), int(SailjailAppPermissions::LaunchNever));
    QCOMPARE(m_daemon.allowed, 2);
    // Not decided: sailjaild prompts again on the next start
    permissions->askAgain();
    QTRY_COMPARE(permissions->launchAllowed(), int(SailjailAppPermissions::LaunchUnset));
    QCOMPARE(m_daemon.allowed, 0);
    delete permissions;
}

// sailjaild lets only root and the group privileged change the settings
void UtSailjailAppPermissions::changeRefused()
{
    m_daemon.denyChanges = true;
    SailjailAppPermissions* permissions = create();
    QTRY_COMPARE(permissions->granted().size(), 2);
    QSignalSpy errorSpy(permissions, &SailjailAppPermissions::errorTextChanged);
    permissions->setGranted(QStringLiteral("Secrets"), true);
    QTRY_COMPARE(errorSpy.size(), 1);
    QCOMPARE(permissions->errorText(), QStringLiteral("Only an administrator can change the permissions of apps"));
    QCOMPARE(permissions->granted(), QStringList({ "Internet", "WebView" }));
    QCOMPARE(m_daemon.granted, QStringList({ "Internet", "WebView" }));
    delete permissions;
}

QTEST_GUILESS_MAIN(UtSailjailAppPermissions)

#include "ut_sailjailapppermissions.moc"
