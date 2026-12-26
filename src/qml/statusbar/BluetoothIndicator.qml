/****************************************************************************************
**
** Copyright (C) 2023-2026 Chupligin Sergey <neochapay@gmail.com>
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

import QtQuick
import Connman
import Nemo
import Nemo.Controls

import org.kde.bluezqt as BluezQt

Item {
    id: bluetoothIndicator

    property double iconSize: parent.height * 0.671875
    property double iconSizeHeight: parent.height
    property bool transparent: true

    width: height
    height: iconSizeHeight
    visible: bluetoothTechnology.powered

    property QtObject _bluetoothManager: BluezQt.Manager
    property QtObject _adapter: _bluetoothManager ? _bluetoothManager.usableAdapter : null
    property bool hasConnectedDevice: {
        if (!_adapter || !_adapter.devices) {
            return false
        }
        var devices = _adapter.devices
        for (var i = 0; i < devices.length; i++) {
            if (devices[i] && devices[i].connected) {
                return true
            }
        }
        return false
    }

    property string transferStatus: (typeof bluetoothObexAgent !== "undefined" && bluetoothObexAgent && bluetoothObexAgent.transferStatus)
                                     ? bluetoothObexAgent.transferStatus
                                     : "idle"
    property bool transferring: transferStatus !== "idle"
                                && transferStatus !== "complete"
                                && transferStatus !== "error"
                                && transferStatus !== ""

    property real pulseOpacity: 1.0

    NemoIcon {
        id: icon
        anchors.centerIn: parent
        width: parent.width
        height: parent.height
        source: "image://theme/bluetooth-b"
        color: bluetoothIndicator.transferring ? "#4da3ff" : (bluetoothIndicator.hasConnectedDevice ? Theme.textColor : "#9a9a9a")
        opacity: bluetoothIndicator.transferring ? bluetoothIndicator.pulseOpacity : (bluetoothIndicator.transparent ? 0.5 : 1.0)
    }

    SequentialAnimation {
        running: bluetoothIndicator.visible && bluetoothIndicator.transferring
        loops: Animation.Infinite
        NumberAnimation { target: bluetoothIndicator; property: "pulseOpacity"; to: 0.25; duration: 500; easing.type: Easing.InOutQuad }
        NumberAnimation { target: bluetoothIndicator; property: "pulseOpacity"; to: 1.0; duration: 500; easing.type: Easing.InOutQuad }
    }

    onTransferringChanged: {
        if (!transferring) {
            pulseOpacity = 1.0
        }
    }

    NetworkTechnology {
        id: bluetoothTechnology
        path: "/net/connman/technology/bluetooth"
    }

    Connections {
        target: _bluetoothManager
        function onUsableAdapterChanged() {
            bluetoothIndicator._adapter = _bluetoothManager ? _bluetoothManager.usableAdapter : null
        }
    }
}
