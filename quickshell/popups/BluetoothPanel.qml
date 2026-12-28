// The Bluetooth devices chip's popup: that list and nothing else.
import QtQuick
import qs.services

Item {
    implicitWidth: 340
    implicitHeight: list.implicitHeight + 16
    BluetoothList {
        id: list
        x: 8; y: 8
        width: parent.width - 16
        active: Panel.popup === "bluetooth"
    }
}
