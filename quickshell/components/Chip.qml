// A clickable bar entry: hover tint, tooltip, buttons and wheel.
import QtQuick
import qs

Rectangle {
    id: chip
    default property alias content: row.data
    property string tip: ""
    property bool active: false
    property int padding: 8
    signal clicked(var mouse)
    signal wheel(int step)
    signal entered()

    implicitWidth: Math.max(height, row.implicitWidth + padding * 2)
    height: parent?.height ?? 26
    radius: height / 2
    color: active ? Qt.alpha(Theme.accent, 0.22) : area.containsMouse ? Theme.tileHover : "transparent"
    Behavior on color { Fade {} }
    property real appear: 0
    Component.onCompleted: appear = 1
    Behavior on appear { Move {} }
    opacity: appear
    scale: (area.pressed ? 0.92 : 1) * (0.6 + 0.4 * appear)
    Behavior on scale { NumberAnimation { duration: Theme.quick } }
    Behavior on implicitWidth { Move {} }

    Row {
        id: row
        anchors.centerIn: parent
        height: parent.height
        spacing: 6
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onClicked: mouse => chip.clicked(mouse)
        onEntered: chip.entered()
        onWheel: w => chip.wheel(w.angleDelta.y > 0 ? 1 : -1)
    }
    readonly property bool hovered: area.containsMouse
}
