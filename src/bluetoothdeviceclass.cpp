/*
 * Copyright (C) 2026 Chupligin Sergey <neochapay@gmail.com>
 *
 * This library is free software; you can redistribute it and/or
 * modify it under the terms of the GNU Library General Public
 * License as published by the Free Software Foundation; either
 * version 2 of the License, or (at your option) any later version.
 *
 * This library is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
 * Library General Public License for more details.
 *
 * You should have received a copy of the GNU Library General Public License
 * along with this library; see the file COPYING.LIB.  If not, write to
 * the Free Software Foundation, Inc., 51 Franklin Street, Fifth Floor,
 * Boston, MA 02110-1301, USA.
 */

#include "bluetoothdeviceclass.h"
#include "logging.h"

#include <QDBusConnection>
#include <QDBusInterface>
#include <QDBusMessage>
#include <QFile>
#include <QGuiApplication>
#include <QScreen>
#include <QTimer>

#include <cmath>

BluetoothDeviceClass::BluetoothDeviceClass(QObject* parent)
    : QObject(parent)
{
}

void BluetoothDeviceClass::apply()
{
    QScreen* screen = QGuiApplication::primaryScreen();
    const QSizeF sizeMm = screen ? screen->physicalSize() : QSizeF();
    if (!screen || sizeMm.width() <= 0 || sizeMm.height() <= 0) {
        if (m_retryCount < 20) {
            ++m_retryCount;
            if (m_retryCount == 1 || m_retryCount % 5 == 0) {
                qCWarning(lcGlacierHomeCoreLog) << "Bluetooth device class: screen size unavailable, retrying"
                                                << "screen" << (screen != nullptr)
                                                << "sizeMm" << sizeMm;
            }
            QTimer::singleShot(3000, this, &BluetoothDeviceClass::apply);
        } else {
            qCWarning(lcGlacierHomeCoreLog) << "Bluetooth device class: screen size unavailable";
        }
        return;
    }

    const qreal diagonalInches = std::sqrt(sizeMm.width() * sizeMm.width() + sizeMm.height() * sizeMm.height()) / 25.4;
    const quint8 major = (diagonalInches < 7.0) ? 0x02 : 0x01; // Phone / Computer
    const quint8 minor = (diagonalInches < 7.0) ? 0x0c : 0x1c; // Smartphone / Tablet
    qCWarning(lcGlacierHomeCoreLog) << "Bluetooth device class candidate" << QString::number((major << 8) | minor, 16)
                                    << "diagonal(in)" << diagonalInches;

    bool hasAdapter = false;
    const QDBusMessage poweredReply = QDBusInterface(QStringLiteral("org.bluez"),
        QStringLiteral("/org/bluez/hci0"),
        QStringLiteral("org.freedesktop.DBus.Properties"),
        QDBusConnection::systemBus())
                                           .call(QStringLiteral("Get"),
                                               QStringLiteral("org.bluez.Adapter1"),
                                               QStringLiteral("Powered"));
    if (poweredReply.type() != QDBusMessage::ErrorMessage) {
        hasAdapter = true;
    }
    if (!hasAdapter) {
        if (m_retryCount < 20) {
            ++m_retryCount;
            QTimer::singleShot(3000, this, &BluetoothDeviceClass::apply);
        } else {
            qCWarning(lcGlacierHomeCoreLog) << "Bluetooth adapter not found via DBus";
        }
        return;
    }

    const QString classFile = QStringLiteral("/tmp/glacier-bt-class");
    QFile file(classFile);
    if (!file.open(QIODevice::WriteOnly | QIODevice::Truncate | QIODevice::Text)) {
        qCWarning(lcGlacierHomeCoreLog) << "Cannot write Bluetooth class request:" << classFile;
        return;
    }
    file.write(QByteArray::number(major) + " " + QByteArray::number(minor) + "\n");
    file.close();

    qCWarning(lcGlacierHomeCoreLog) << "Requested Bluetooth device class via system helper"
                                    << QString::number((major << 8) | minor, 16)
                                    << "diagonal(in)" << diagonalInches;
}
