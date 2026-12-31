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

#include "sailjailprompt.h"

#include <QDBusConnection>

namespace {
const auto PromptErrorDenied = QStringLiteral("com.jolla.windowprompt.Denied");
const auto PromptErrorDismissed = QStringLiteral("com.jolla.windowprompt.Dismissed");
const auto PromptErrorCanceled = QStringLiteral("com.jolla.windowprompt.Canceled");
}

SailjailPrompt::SailjailPrompt(const QString& objectPath, QObject* parent)
    : QObject(parent)
    , m_objectPath(objectPath)
    , m_waitActive(false)
    , m_finished(false)
{
}

SailjailPrompt::~SailjailPrompt()
{
    // Safety net: never leave sailjaild hanging
    if (!m_finished) {
        finish(false);
    }
}

bool SailjailPrompt::registerOnBus()
{
    return QDBusConnection::sessionBus().registerObject(
        m_objectPath, this, QDBusConnection::ExportScriptableSlots);
}

void SailjailPrompt::wait(const QDBusMessage& message)
{
    if (m_finished) {
        QDBusConnection::sessionBus().send(
            message.createErrorReply(PromptErrorCanceled,
                QStringLiteral("Prompt is already finished")));
        return;
    }

    if (m_waitActive) {
        QDBusConnection::sessionBus().send(
            message.createErrorReply(PromptErrorCanceled,
                QStringLiteral("Prompt is already being waited on")));
        return;
    }

    message.setDelayedReply(true);
    m_waitMessage = message;
    m_waitActive = true;
}

void SailjailPrompt::cancel()
{
    // sailjaild lost interest (session change etc.)
    finish(false, PromptErrorCanceled, QStringLiteral("Prompt canceled"));
}

void SailjailPrompt::accept()
{
    finish(true);
}

void SailjailPrompt::deny()
{
    finish(false, PromptErrorDenied, QStringLiteral("Denied by user"));
}

void SailjailPrompt::dismiss()
{
    finish(false, PromptErrorDismissed, QStringLiteral("Dismissed by user"));
}

void SailjailPrompt::finish(bool allowed, const QString& errorName,
    const QString& errorMessage)
{
    if (m_finished) {
        return;
    }
    m_finished = true;

    if (m_waitActive) {
        QDBusMessage reply = allowed
            ? m_waitMessage.createReply()
            : m_waitMessage.createErrorReply(
                  errorName.isEmpty() ? PromptErrorDenied : errorName,
                  errorMessage.isEmpty() ? QStringLiteral("Denied") : errorMessage);
        QDBusConnection::sessionBus().send(reply);
        m_waitActive = false;
    }

    QDBusConnection::sessionBus().unregisterObject(m_objectPath);

    emit closed();
}
