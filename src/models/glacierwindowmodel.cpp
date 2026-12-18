/****************************************************************************************
**
** Copyright (C) 2024 Chupligin Sergey <neochapay@gmail.com>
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

#include "glacierwindowmodel.h"
#include <QStringList>
#include <lipstickcompositor.h>

GlacierWindowModel::GlacierWindowModel()
    : WindowModel()
{
}

bool GlacierWindowModel::approveWindow(LipstickCompositorWindow* window)
{
    return window->isInProcess() == false
        && window->category() != QLatin1String("overlay")
        && window->category() != QLatin1String("cover")
        && window->title() != QLatin1String("maliit-server")
        && window->title() != QLatin1String("maliit6-server");
}

bool GlacierWindowModel::belongsTo(QObject* window, LauncherItem* app) const
{
    LipstickCompositorWindow* compositorWindow = qobject_cast<LipstickCompositorWindow*>(window);
    if (compositorWindow == nullptr || app == nullptr) {
        return false;
    }
    return matchesApp(compositorWindow->appId(), compositorWindow->title(),
        app->title(), app->fileID(), app->exec());
}

bool GlacierWindowModel::matchesApp(const QString& windowAppId, const QString& windowTitle,
    const QString& appTitle, const QString& appFileId, const QString& appExec)
{
    if (windowAppId.isEmpty()) {
        return windowTitle == appTitle;
    }
    QString desktopName = appFileId;
    if (desktopName.endsWith(QLatin1String(".desktop"))) {
        desktopName.chop(8);
    }
    if (windowAppId == desktopName) {
        return true;
    }
    // The program can be behind others: "env NAME=value /usr/bin/program"
    const QStringList words = appExec.split(QLatin1Char(' '), Qt::SkipEmptyParts);
    for (const QString& word : words) {
        if (word.startsWith(QLatin1Char('-'))) {
            continue;
        }
        QString program = word.section(QLatin1Char('/'), -1);
        if (windowAppId == program || windowAppId.endsWith(QLatin1Char('.') + program)) {
            return true;
        }
    }
    return false;
}

int GlacierWindowModel::windowIdForApp(LauncherItem* app) const
{
    LipstickCompositor* compositor = LipstickCompositor::instance();
    if (compositor == nullptr) {
        return 0;
    }
    for (int i = 0; i < itemCount(); i++) {
        int id = windowId(i);
        if (belongsTo(compositor->windowForId(id), app)) {
            return id;
        }
    }
    return 0;
}
