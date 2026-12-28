import QtQuick
import qs

Rectangle {
    id: button
    property alias icon: glyph.text
    property int size: 36
    property bool filled: false
    property bool on: false
    property color tint: Theme.fg
    signal clicked()

    implicitWidth: size
    implicitHeight: size
    radius: size / 2
    opacity: enabled ? 1 : 0.35
    color: filled ? (area.containsMouse ? Theme.accentAlt : Theme.accent)
        : area.containsMouse ? Theme.tileHover : "transparent"
    Behavior on color { Fade {} }
    scale: area.pressed ? 0.9 : 1
    Behavior on scale { NumberAnimation { duration: Theme.move; easing.type: Easing.OutBack } }
    Behavior on opacity { NumberAnimation { duration: Theme.quick } }

    Glyph {
        id: glyph
        anchors.centerIn: parent
        font.pixelSize: button.size * 0.48
        color: button.filled ? Theme.onAccent : button.on ? Theme.accent : button.tint
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        onClicked: button.clicked()
    }
}
