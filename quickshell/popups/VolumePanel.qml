// The volume chip's popup: one upright level that fills from the bottom, after
// Caelestia's. Drag the knob or scroll; the icon at the foot mutes.
import QtQuick
import qs
import qs.components
import qs.services

Item {
    id: root
    implicitWidth: 64
    implicitHeight: 236

    readonly property real level: Math.max(0, Math.min(1, area.pressed && !area.muting ? area.dragged : Audio.volume))
    // rises to the level as the popup unrolls
    property real shown: Panel.popup === "volume" ? level : 0
    Behavior on shown { enabled: !area.pressed; NumberAnimation { duration: Theme.slow; easing.type: Easing.OutCubic } }

    Rectangle {
        id: track
        anchors.horizontalCenter: parent.horizontalCenter
        y: 12
        width: 32; height: parent.height - 24
        radius: width / 2
        color: Theme.tileHover

        readonly property real foot: 34                  // the mute icon's room
        readonly property real travel: height - foot - knob.height

        Rectangle {
            anchors.bottom: parent.bottom
            width: parent.width
            height: parent.height - knob.y - knob.height / 2 + width / 2
            radius: width / 2
            color: Audio.muted ? Theme.fgDim : Theme.accent
            Behavior on color { Fade {} }
        }
        Glyph {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            height: track.foot
            text: Audio.icon
            font.pixelSize: 16
            color: Theme.onAccent
        }
        Rectangle {
            id: knob
            anchors.horizontalCenter: parent.horizontalCenter
            y: (1 - root.shown) * track.travel
            width: 40; height: 40; radius: 20
            color: Theme.surface
            border.width: 3
            border.color: Audio.muted ? Theme.fgDim : Theme.accent
            scale: area.pressed && !area.muting ? 1.12 : area.containsMouse ? 1.05 : 1
            Behavior on scale { NumberAnimation { duration: Theme.move; easing.type: Easing.OutBack } }
            Label {
                anchors.centerIn: parent
                text: Math.round(root.level * 100)
                font.pixelSize: 12
                font.weight: Font.DemiBold
                font.features: ({ "tnum": 1 })
            }
        }
        MouseArea {
            id: area
            anchors.fill: parent
            anchors.leftMargin: -8; anchors.rightMargin: -8
            hoverEnabled: true
            property real dragged: 0
            property bool muting: false
            function at(y) { return Math.max(0, Math.min(1, 1 - (y - knob.height / 2) / track.travel)); }
            onPressed: m => {
                muting = m.y > height - track.foot;
                if (muting) return;
                dragged = at(m.y);
                Audio.set(Audio.sink, dragged);
            }
            onPositionChanged: m => {
                if (!pressed || muting) return;
                dragged = at(m.y);
                Audio.set(Audio.sink, dragged);
            }
            onReleased: if (muting) Audio.toggleMute(Audio.sink)
            onWheel: w => Audio.set(Audio.sink, Audio.volume + (w.angleDelta.y > 0 ? 0.05 : -0.05))
        }
    }
}
