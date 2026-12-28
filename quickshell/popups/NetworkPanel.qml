// The networks chip's popup: that list and nothing else.
import QtQuick
import qs.services

Item {
    implicitWidth: 340
    implicitHeight: list.implicitHeight + 16
    NetworkList {
        id: list
        x: 8; y: 8
        width: parent.width - 16
        active: Panel.popup === "network"
    }
}
