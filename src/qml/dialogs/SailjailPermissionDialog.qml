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

import QtQuick
import Nemo.Controls

import Nemo.Dialogs 1.0

QueryDialog {
    id: sailjailPermissionDialog

    property string appName: ""
    property string appIcon: ""
    property string permissionText: ""

    visible: sailjailPromptAgent.activePrompt !== null
             && LipstickSettings.lockscreenVisible !== true

    inline: false

    icon: {
        // Desktop files may use either an absolute path or a theme icon name
        if (appIcon === "") {
            return "image://theme/settings"
        }
        if (appIcon.charAt(0) === "/") {
            return "file://" + appIcon
        }
        return "image://theme/" + appIcon
    }
    headingText: qsTr("%1 requests access to").arg(appName)
    subLabelText: permissionText

    acceptText: qsTr("Allow")
    cancelText: qsTr("Deny")

    onAccepted: {
        if (sailjailPromptAgent.activePrompt) {
            sailjailPromptAgent.activePrompt.accept()
        }
    }

    onCanceled: {
        if (sailjailPromptAgent.activePrompt) {
            sailjailPromptAgent.activePrompt.deny()
        }
    }

    Connections {
        target: sailjailPromptAgent
        function onPromptRequested(appName, appIcon, permissionNames, permissionDescriptions) {
            sailjailPermissionDialog.appName = appName
            sailjailPermissionDialog.appIcon = appIcon
            sailjailPermissionDialog.permissionText = permissionNames.join(", ")
        }
    }
}
