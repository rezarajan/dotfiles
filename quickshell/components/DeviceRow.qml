// A network or device in an expanded list: icon, name, state; click to act,
// hover for the forget button.
import QtQuick
import qs

Rectangle {
    id: row
    property string icon: ""
    property string title: ""
    property string detail: ""
    property bool current: false
    property bool busy: false
    property bool forgettable: false
    signal clicked()
    signal forget()

    height: 40
    radius: Theme.radius
    color: area.containsMouse ? Theme.tileHover : current ? Theme.tile : "transparent"
    Behavior on color { Fade {} }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        onClicked: row.clicked()
    }
    Glyph {
        x: 12; height: parent.height
        text: row.icon
        color: row.current ? Theme.accent : Theme.fg
        SequentialAnimation on opacity {
            running: row.busy && row.visible
            loops: Animation.Infinite
            alwaysRunToEnd: true
            NumberAnimation { to: 0.25; duration: Theme.slow }
            NumberAnimation { to: 1; duration: Theme.slow }
        }
    }
    Column {
        x: 40
        width: parent.width - x - 40
        anchors.verticalCenter: parent.verticalCenter
        Label { width: parent.width; text: row.title; font.weight: row.current ? Font.DemiBold : Font.Normal }
        Label { width: parent.width; text: row.detail; visible: text !== ""; font.pixelSize: 11; color: row.current ? Theme.accent : Theme.fgDim }
    }
    IconButton {
        anchors.right: parent.right; anchors.rightMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        size: 28
        icon: "󰩹"; tip: "Forget"
        visible: row.forgettable && (area.containsMouse || hover.hovered)
        onClicked: row.forget()
    }
    HoverHandler { id: hover }
}
