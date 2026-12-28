// A one-line label with a width cap. Longer text rests on its start, eases into
// a slow endless scroll and comes to rest there again; the glyphs themselves
// fade out at the edges, so it holds over blur and translucent surfaces.
import QtQuick
import QtQuick.Effects
import qs

Item {
    id: root
    property string text: ""
    property color color: Theme.fg
    property font font: probe.font
    property real maxWidth: 10000
    property real speed: 32              // px per second
    readonly property real gap: 40       // between the end and the next start
    readonly property real fade: 18
    property string shown: ""
    property real offset: 0
    property real leftFade: offset > 0.5 ? 1 : 0
    Behavior on leftFade { NumberAnimation { duration: Theme.slow } }

    readonly property bool overflowing: probe.implicitWidth > maxWidth + 0.5
    readonly property real distance: probe.implicitWidth + gap
    implicitWidth: Math.min(Math.ceil(probe.implicitWidth), maxWidth)
    implicitHeight: probe.implicitHeight
    Component.onCompleted: shown = text
    onTextChanged: change.restart()

    Label { id: probe; visible: false; text: root.shown; font: root.font; elide: Text.ElideNone }

    Item {
        id: view
        width: root.width; height: root.height
        clip: true
        layer.enabled: root.overflowing
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: mask
            // together these make the mask's alpha a straight, soft ramp
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1.0
        }
        Row {
            id: strip
            x: -root.offset
            height: parent.height
            spacing: root.gap
            Repeater {
                model: root.overflowing ? 2 : 1
                Label {
                    height: strip.height
                    text: root.shown
                    font: root.font
                    color: root.color
                    elide: Text.ElideNone
                }
            }
        }
    }
    Item {
        id: mask
        width: root.width; height: root.height
        visible: false
        layer.enabled: root.overflowing
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: Qt.rgba(0, 0, 0, 1 - root.leftFade) }
                GradientStop { position: Math.min(0.4, root.fade / Math.max(1, root.width)); color: "black" }
                GradientStop { position: 1 - Math.min(0.4, root.fade / Math.max(1, root.width)); color: "black" }
                GradientStop { position: 1; color: "transparent" }
            }
        }
    }

    // ramps cover `ramp` px and end at cruising speed, so there is no jolt
    readonly property real ramp: Math.min(24, distance / 4)
    SequentialAnimation {
        id: scroll
        running: root.overflowing && root.visible && !change.running
        loops: Animation.Infinite
        onStopped: root.offset = 0
        PropertyAction { target: root; property: "offset"; value: 0 }
        PauseAnimation { duration: 2500 }
        NumberAnimation { target: root; property: "offset"; to: root.ramp; duration: 2000 * root.ramp / root.speed; easing.type: Easing.InQuad }
        NumberAnimation { target: root; property: "offset"; to: root.distance - root.ramp; duration: 1000 * Math.max(0, root.distance - 2 * root.ramp) / root.speed }
        NumberAnimation { target: root; property: "offset"; to: root.distance; duration: 2000 * root.ramp / root.speed; easing.type: Easing.OutQuad }
    }

    // a new title slides the old one out and itself in
    SequentialAnimation {
        id: change
        ParallelAnimation {
            NumberAnimation { target: view; property: "opacity"; to: 0; duration: Theme.quick }
            NumberAnimation { target: view; property: "y"; to: -6; duration: Theme.quick }
        }
        ScriptAction { script: { root.shown = root.text; root.offset = 0; view.y = 8; } }
        ParallelAnimation {
            NumberAnimation { target: view; property: "opacity"; to: 1; duration: Theme.move }
            Move { target: view; property: "y"; to: 0 }
        }
    }
}
