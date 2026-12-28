// Thin track that thickens under the pointer. `moved` carries 0..1.
import QtQuick
import qs

Item {
    id: slider
    property real value: 0
    property color fill: Theme.accent
    property bool live: true         // false: report only on release (seeking)
    signal moved(real value)

    implicitHeight: 20
    property real dragged: 0
    property real shown: Math.max(0, Math.min(1, area.pressed ? dragged : value))
    Behavior on shown { enabled: !area.pressed; SmoothedAnimation { duration: Theme.move; velocity: -1 } }
    readonly property bool hot: area.containsMouse || area.pressed

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: slider.hot ? 8 : 5
        radius: height / 2
        color: Theme.tileHover
        Behavior on height { Move {} }
        Rectangle {
            width: Math.max(parent.height, parent.width * slider.shown)
            height: parent.height
            radius: height / 2
            color: slider.fill
        }
    }
    Rectangle {
        x: slider.shown * (slider.width - width)
        anchors.verticalCenter: parent.verticalCenter
        width: 14; height: 14; radius: 7
        color: Theme.fg
        scale: slider.hot ? 1 : 0
        Behavior on scale { NumberAnimation { duration: Theme.move; easing.type: Easing.OutBack } }
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        function at(x) { return Math.max(0, Math.min(1, x / width)); }
        onPressed: m => { slider.dragged = at(m.x); if (slider.live) slider.moved(slider.dragged); }
        onPositionChanged: m => {
            if (!pressed) return;
            slider.dragged = at(m.x);
            if (slider.live) slider.moved(slider.dragged);
        }
        onReleased: if (!slider.live) slider.moved(slider.dragged)
        onWheel: w => slider.moved(Math.max(0, Math.min(1, slider.value + (w.angleDelta.y > 0 ? 0.05 : -0.05))))
    }
}
