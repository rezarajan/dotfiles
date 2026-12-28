// Left of the clock: art and title. A click opens the hub.
import Quickshell.Widgets
import QtQuick
import qs
import qs.components
import qs.services

Pill {
    id: root
    required property var bar
    visible: Media.player !== null

    Chip {
        id: track
        padding: 4
        active: Panel.popup === "media"
        ClippingRectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: 20; height: 20; radius: 10
            color: Theme.tile
            Glyph { anchors.centerIn: parent; text: "󰝚"; font.pixelSize: 12 }
            Image {
                anchors.fill: parent
                source: Media.player?.trackArtUrl ?? ""
                fillMode: Image.PreserveAspectCrop
                sourceSize: Qt.size(64, 64)
                asynchronous: true
                opacity: status === Image.Ready ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: Theme.slow } }
            }
        }
        Marquee {
            anchors.verticalCenter: parent.verticalCenter
            maxWidth: 180
            width: implicitWidth
            Behavior on width { Move {} }
            text: Media.player?.trackTitle || Media.player?.identity || ""
        }
        Item { width: 2; height: 1 }
        onClicked: mouse => {
            if (mouse.button === Qt.MiddleButton) Media.player?.togglePlaying();
            else if (mouse.button === Qt.RightButton) Media.player?.next();
            else Panel.toggle("media", root.bar.screen, 0);
        }
        onWheel: step => Audio.set(Audio.sink, Audio.volume + step * 0.05)
        onHoveredChanged: root.bar.hint(track, hovered
            ? [Media.player?.trackTitle, Media.player?.trackArtist].filter(s => s).join(" — ") : "")
    }
}
