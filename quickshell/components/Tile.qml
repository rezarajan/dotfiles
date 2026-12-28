// Quick toggle: icon, name and state.
import QtQuick
import qs

Rectangle {
    id: tile
    property alias icon: glyph.text
    property string title: ""
    property string detail: ""
    property bool on: false
    signal clicked()
    property bool expandable: false  // chevron, or right-click, shows the list
    property bool expanded: false
    signal expand()

    implicitHeight: 56
    radius: on ? height / 2 : Theme.radius
    color: on ? (area.containsMouse ? Theme.accentAlt : Theme.accent)
        : area.containsMouse ? Theme.tileHover : Theme.tile
    scale: area.pressed ? 0.96 : 1
    Behavior on radius { Move {} }
    Behavior on color { Fade {} }
    Behavior on scale { NumberAnimation { duration: Theme.quick } }

    Glyph {
        id: glyph
        x: 16
        anchors.verticalCenter: parent.verticalCenter
        font.pixelSize: 19
        color: tile.on ? Theme.onAccent : Theme.fg
    }
    Column {
        x: 46
        width: parent.width - x - (tile.expandable ? 40 : 10)
        anchors.verticalCenter: parent.verticalCenter
        Label { width: parent.width; text: tile.title; font.weight: Font.DemiBold; color: tile.on ? Theme.onAccent : Theme.fg }
        Label {
            width: parent.width; text: tile.detail; font.pixelSize: 11
            visible: text !== ""
            color: tile.on ? Qt.alpha(Theme.onAccent, 0.8) : Theme.fgDim
        }
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: m => m.button === Qt.RightButton && tile.expandable ? tile.expand() : tile.clicked()
    }
    IconButton {
        visible: tile.expandable
        anchors.right: parent.right; anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        size: 30
        icon: "󰅀"
        tint: tile.on ? Theme.onAccent : Theme.fg
        tip: tile.expanded ? "Hide list" : "Show all"
        rotation: tile.expanded ? 180 : 0
        Behavior on rotation { Move {} }
        onClicked: tile.expand()
    }
}
