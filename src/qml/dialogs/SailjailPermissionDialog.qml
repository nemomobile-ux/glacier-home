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
import Nemo
import Nemo.Controls
import org.nemomobile.glacier

import Nemo.Dialogs 1.0

import "../applauncher"

QueryDialog {
    id: sailjailPermissionDialog

    property string appName: ""
    property string appIcon: ""
    property string permissionText: ""
    property string desktopFile: ""
    // The LauncherFolderModel of the launcher: an app the user takes out of the sandbox starts again from it
    property var launcherModel: null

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
        function onPromptRequested(appName, appIcon, permissionNames, permissionDescriptions, desktopFile) {
            sailjailPermissionDialog.appName = appName
            sailjailPermissionDialog.appIcon = appIcon
            sailjailPermissionDialog.permissionText = permissionNames.join(", ")
            sailjailPermissionDialog.desktopFile = desktopFile
        }
    }

    // An app without an [X-Sailjail] section of its own gets the default profile; the user may run it without
    SailjailAppPermissions {
        id: promptedApp
        // lipstick and sailjaild name an app by its desktop file without ".desktop"
        application: sailjailPermissionDialog.desktopFile.replace(/^.*\//, "").replace(/\.desktop$/, "")
    }

    function runWithoutSandbox() {
        // Not a decision for sailjaild: it asks again when the user turns the sandbox on in the launcher menu
        if (sailjailPromptAgent.activePrompt) {
            sailjailPromptAgent.activePrompt.dismiss()
        }
        const apps = sailjailPermissionDialog.launcherModel ? sailjailPermissionDialog.launcherModel.allItems : null
        for (let i = 0; apps && i < apps.itemCount; i++) {
            const app = apps.get(i)
            if (app.filePath === sailjailPermissionDialog.desktopFile) {
                // lipstick keeps the choice and starts the app without sailjail
                app.sandboxingDisabled = true
                app.launchApplication()
                return
            }
        }
    }

    Column {
        id: sandboxChoice
        width: parent.width - Theme.itemSpacingLarge * 2
        visible: promptedApp.mode === "Compatibility"
        spacing: Theme.itemSpacingMedium
        anchors {
            bottom: parent.bottom
            // Above the Allow and Deny buttons of the dialog
            bottomMargin: Theme.itemHeightLarge + Theme.itemSpacingSmall * 2 + Theme.itemSpacingLarge
            horizontalCenter: parent.horizontalCenter
        }

        Label {
            width: parent.width
            text: qsTr("This app has no sandbox profile of its own: in the sandbox it may miss its settings and files.")
                  + " " + qsTr("Without the sandbox it can read and change all your files and settings.")
            font.pixelSize: Theme.fontSizeSmall
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            opacity: 0.7
        }

        Button {
            width: parent.width
            height: Theme.itemHeightMedium
            text: qsTr("Run without sandbox")
            onClicked: sailjailPermissionDialog.runWithoutSandbox()
        }
    }
}
