/****************************************************************************************
**
** Copyright (C) 2026 Chupligin Sergey <neochapay@gmail.com>
** All rights reserved.
**
** This file may be used under the terms of BSD license as follows:
**
** Redistribution and use in source and binary forms, with or without
** modification, are permitted provided that the following conditions are met:
**     * Redistributions of source code must retain the above copyright
**       notice, this list of conditions and the disclaimer.
**     * Redistributions in binary form must reproduce the above copyright
**       notice, this list of conditions and the disclaimer in the
**       documentation and/or other materials provided with the distribution.
**     * Neither the name of the copyright holder nor the names of its
**       contributors may be used to endorse or promote products derived from
**       this software without specific prior written permission.
**
** THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS"
** AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
** IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE
** DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDER OR CONTRIBUTORS BE LIABLE
** FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL
** DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR
** SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER
** CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY,
** OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE
** OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
**
****************************************************************************************/

#include "sailjailpromptagent.h"
#include "sailjailprompt.h"

#include <QDBusConnection>
#include <QDBusMetaType>
#include <QDebug>
#include <QFile>
#include <QFileInfo>
#include <QSettings>

namespace {
const auto WindowPromptService = QStringLiteral("com.jolla.windowprompt");
const auto WindowPromptObjectPath = QStringLiteral("/com/jolla/windowprompt");
}

/* QtDBus has no built-in support for a{sas}, register it explicitly */
Q_DECLARE_METATYPE(SailjailPermissionsMap)

static QDBusArgument& operator<<(QDBusArgument& argument, const SailjailPermissionsMap& map)
{
    argument.beginMap(QMetaType::fromType<QString>(), QMetaType::fromType<QStringList>());
    for (auto it = map.constBegin(); it != map.constEnd(); ++it) {
        argument.beginMapEntry();
        argument << it.key() << it.value();
        argument.endMapEntry();
    }
    argument.endMap();
    return argument;
}

static const QDBusArgument& operator>>(const QDBusArgument& argument, SailjailPermissionsMap& map)
{
    argument.beginMap();
    map.clear();
    while (!argument.atEnd()) {
        QString key;
        QStringList value;
        argument.beginMapEntry();
        argument >> key >> value;
        argument.endMapEntry();
        map.insert(key, value);
    }
    argument.endMap();
    return argument;
}

SailjailPromptAgent::SailjailPromptAgent(QObject* parent)
    : QObject(parent)
    , m_activePrompt(nullptr)
    , m_serial(0)
{
    qDBusRegisterMetaType<SailjailPermissionsMap>();
    registerOnBus();
}

SailjailPromptAgent::~SailjailPromptAgent()
{
    QDBusConnection::sessionBus().unregisterObject(WindowPromptObjectPath);
    QDBusConnection::sessionBus().unregisterService(WindowPromptService);
}

bool SailjailPromptAgent::registerOnBus()
{
    QDBusConnection bus = QDBusConnection::sessionBus();

    if (!bus.registerService(WindowPromptService)) {
        qWarning() << Q_FUNC_INFO << "failed to register" << WindowPromptService;
        return false;
    }

    if (!bus.registerObject(WindowPromptObjectPath, this,
            QDBusConnection::ExportScriptableSlots)) {
        qWarning() << Q_FUNC_INFO << "failed to register" << WindowPromptObjectPath;
        return false;
    }

    return true;
}

QDBusObjectPath SailjailPromptAgent::newPermissionPrompt(const QString& desktopFile,
    const QMap<QString, QStringList>& permissions)
{
    QString appIcon;
    QString appName = QStringLiteral("Unknown application");

    // Resolve application name and icon from the desktop file
    if (QFile::exists(desktopFile)) {
        QSettings desktop(desktopFile, QSettings::IniFormat);
        appName = desktop.value(QStringLiteral("Desktop Entry/Name"), appName).toString();
        appIcon = desktop.value(QStringLiteral("Desktop Entry/Icon")).toString();
    }

    // The "required" key lists permission definition file paths
    QStringList permissionFiles = permissions.value(QStringLiteral("required"));

    QStringList permissionNames;
    QStringList permissionDescriptions;

    for (const QString& file : permissionFiles) {
        const QFileInfo info(file);
        const QString name = info.completeBaseName();

        QString description;
        QFile permissionFile(file);
        if (permissionFile.open(QIODevice::ReadOnly | QIODevice::Text)) {
            while (!permissionFile.atEnd()) {
                const QString line = QString::fromUtf8(permissionFile.readLine()).trimmed();
                if (line.startsWith(QLatin1String("# x-sailjail-long-description = "))) {
                    description = line.mid(QStringLiteral("# x-sailjail-long-description = ").length());
                    break;
                }
            }
        }

        permissionNames.append(name);
        permissionDescriptions.append(description);
    }

    const QString objectPath = QStringLiteral("%1/prompt%2").arg(WindowPromptObjectPath).arg(++m_serial);

    SailjailPrompt* prompt = new SailjailPrompt(objectPath, this);
    connect(prompt, &SailjailPrompt::closed, this, &SailjailPromptAgent::onPromptClosed);

    if (!prompt->registerOnBus()) {
        prompt->deleteLater();
        return QDBusObjectPath();
    }

    if (m_activePrompt) {
        // sailjaild drives one prompt at a time, but do not lose
        // any unexpected extra requests: deny the previous one.
        qWarning() << Q_FUNC_INFO << "replacing an already active prompt";
        m_activePrompt->deny();
    }

    m_activePrompt = prompt;
    emit activePromptChanged();
    emit promptRequested(appName, appIcon, permissionNames, permissionDescriptions, desktopFile);

    return QDBusObjectPath(objectPath);
}

void SailjailPromptAgent::onPromptClosed()
{
    SailjailPrompt* prompt = qobject_cast<SailjailPrompt*>(sender());
    if (prompt && prompt == m_activePrompt) {
        m_activePrompt = nullptr;
        emit activePromptChanged();
    }
    if (prompt) {
        prompt->deleteLater();
    }
}
