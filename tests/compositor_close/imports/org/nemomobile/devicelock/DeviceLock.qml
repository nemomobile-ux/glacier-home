pragma Singleton
import QtQuick

QtObject {
    enum LockState { Unlocked, Locked }

    property int state: DeviceLock.Unlocked
}
