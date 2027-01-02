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

#ifndef SailjailPromptAgent_H
#define SailjailPromptAgent_H

#include <QDBusObjectPath>
#include <QMap>
#include <QObject>

class SailjailPrompt;

/* QtDBus has no built-in support for a{sas} */
typedef QMap<QString, QStringList> SailjailPermissionsMap;

/*
 * Sailjail permission prompt agent.
 *
 * Implements the "com.jolla.windowprompt" session bus service expected by
 * sailjaild: newPermissionPrompt() creates a per-request prompt object which
 * sailjaild then waits on. Accepting the prompt is signalled by returning
 * from wait(); denying or dismissing it is signalled by an error reply.
 * sailjaild itself persists the decision, so the agent needs no extra
 * privileges.
 */
class SailjailPromptAgent : public QObject {
    Q_OBJECT
    Q_CLASSINFO("D-Bus Interface", "com.jolla.windowprompt")
    Q_PROPERTY(SailjailPrompt* activePrompt READ activePrompt NOTIFY activePromptChanged)

public:
    explicit SailjailPromptAgent(QObject* parent = nullptr);
    ~SailjailPromptAgent();

    SailjailPrompt* activePrompt() const { return m_activePrompt; }

signals:
    void activePromptChanged();
    void promptRequested(const QString& appName,
        const QString& appIcon,
        const QStringList& permissionNames,
        const QStringList& permissionDescriptions,
        const QString& desktopFile);

public slots:
    Q_SCRIPTABLE QDBusObjectPath newPermissionPrompt(const QString& desktopFile,
        const SailjailPermissionsMap& permissions);

private slots:
    void onPromptClosed();

private:
    bool registerOnBus();

    SailjailPrompt* m_activePrompt;
    int m_serial;
};

#endif // SailjailPromptAgent_H
