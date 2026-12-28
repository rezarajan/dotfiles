// Right of the clock: spectrum, previous, play/pause, next.
import QtQuick
import qs
import qs.components
import qs.services

Pill {
    id: root
    required property var bar
    visible: Media.player !== null
    spacing: 0

    component Button: IconButton {
        id: button
        property string label: ""
        anchors.verticalCenter: parent.verticalCenter
        size: 26
        // the bar is too short for the button's own label: use its tooltip
        HoverHandler { onHoveredChanged: root.bar.hint(button, hovered ? button.label : "") }
    }

    Spectrum {
        visible: Media.playing
        anchors.verticalCenter: parent.verticalCenter
        height: 16
        count: 16
        barWidth: 3
    }
    Item { visible: Media.playing; width: 8; height: 1 }
    Button {
        icon: "󰒮"; label: "Previous"
        enabled: Media.player?.canGoPrevious ?? false
        onClicked: Media.player.previous()
    }
    Button {
        icon: Media.playing ? "󰏤" : "󰐊"; label: Media.playing ? "Pause" : "Play"
        enabled: Media.player?.canTogglePlaying ?? false
        onClicked: Media.player.togglePlaying()
    }
    Button {
        icon: "󰒭"; label: "Next"
        enabled: Media.player?.canGoNext ?? false
        onClicked: Media.player.next()
    }
}
