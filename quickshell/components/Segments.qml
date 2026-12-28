// A row of choices in one pill, the current one filled.
import QtQuick
import qs

Rectangle {
    id: root
    required property var choices   // [{ label, icon?, value }]
    property var current
    signal picked(var value)

    readonly property bool iconic: choices.some(c => c.icon !== undefined)
    implicitHeight: iconic ? 52 : 32
    radius: Theme.radius
    color: Theme.tile

    Row {
        x: 3; y: 3
        Repeater {
            model: root.choices
            Rectangle {
                id: segment
                required property var modelData
                readonly property bool on: modelData.value === root.current
                width: (root.width - 6) / root.choices.length
                height: root.height - 6
                radius: Theme.radius - 3
                color: on ? Theme.accent : area.containsMouse ? Theme.tileHover : "transparent"
                Behavior on color { Fade {} }
                Column {
                    anchors.centerIn: parent
                    spacing: 2
                    Glyph {
                        anchors.horizontalCenter: parent.horizontalCenter
                        visible: root.iconic
                        text: segment.modelData.icon ?? ""
                        color: segment.on ? Theme.onAccent : Theme.fg
                    }
                    Label {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: segment.modelData.label
                        font.pixelSize: 11
                        color: segment.on ? Theme.onAccent : Theme.fg
                        font.weight: segment.on ? Font.DemiBold : Font.Normal
                    }
                }
                MouseArea {
                    id: area
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: root.picked(segment.modelData.value)
                }
            }
        }
    }
}
