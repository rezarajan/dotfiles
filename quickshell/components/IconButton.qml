import QtQuick
import QtQuick.Window
import qs

Rectangle {
    id: button
    property alias icon: glyph.text
    property int size: 36
    property bool filled: false
    property bool on: false
    property color tint: Theme.fg
    property string tip: ""
    signal clicked()
    readonly property bool hovered: area.containsMouse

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

    Timer { id: delay; interval: 450; running: area.containsMouse && button.tip !== "" }
    // Lives on the window, so neither the panel's clip nor a sibling covers it
    Rectangle {
        id: label
        readonly property bool wanted: area.containsMouse && button.visible && button.tip !== "" && !delay.running
        parent: button.Window.contentItem
        z: 100
        width: caption.implicitWidth + 16
        height: caption.implicitHeight + 8
        radius: height / 2
        color: Theme.surface
        border.width: 1
        border.color: Theme.hairline
        opacity: wanted ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: Theme.quick } }
        onWantedChanged: if (wanted) place()
        // above the button, or below it at the top edge of the window
        function place() {
            const at = button.mapToItem(parent, button.width / 2, 0);
            x = Math.round(Math.max(4, Math.min(parent.width - width - 4, at.x - width / 2)));
            y = Math.round(at.y - height - 4 >= 0 ? at.y - height - 4 : at.y + button.height + 4);
        }
        Label { id: caption; anchors.centerIn: parent; text: button.tip; font.pixelSize: 11; elide: Text.ElideNone }
    }
}
