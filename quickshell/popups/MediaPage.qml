// The hub's media tab: cover spinning inside a radial spectrum; title,
// transport, seek, volume and the other players centred beside it.
import Quickshell.Widgets
import QtQuick
import qs
import qs.components
import qs.services

Item {
    id: root
    property bool active: false
    implicitHeight: Math.max(stage.height, column.implicitHeight) + 28
    readonly property var player: Media.player
    readonly property bool timed: (player?.lengthSupported ?? false) && player.length > 0

    // MPRIS positions are not pushed; ask while the tab is up
    Timer {
        interval: 200; repeat: true
        running: root.active && Media.playing
        onTriggered: root.player.positionChanged()
    }

    Item {
        id: stage
        x: 20
        anchors.verticalCenter: parent.verticalCenter
        width: 220; height: 220

        // spectrum: the 48 bands, mirrored left and right from the top
        Repeater {
            model: 96
            Item {
                required property int index
                readonly property real level: Math.min(1, Cava.levels[index < 48 ? index : 95 - index] ?? 0)
                x: stage.width / 2; y: stage.height / 2
                rotation: (index + 0.5) * 3.75
                Rectangle {
                    x: -width / 2
                    y: -78 - height
                    width: 2.5
                    height: 3 + parent.level * 28
                    radius: 1.25
                    antialiasing: true
                    color: Qt.alpha(Theme.accent, 0.45 + 0.55 * parent.level)
                    Behavior on height { enabled: !Media.playing; Move {} }
                }
            }
        }
        ClippingRectangle {
            anchors.centerIn: parent
            width: 144; height: 144; radius: 72
            color: Theme.tile
            // turns like a record; pausing holds the angle
            NumberAnimation on rotation {
                from: 0; to: 360; duration: 20000; loops: Animation.Infinite
                running: root.active
                paused: running && !Media.playing
            }
            Glyph { anchors.centerIn: parent; text: "󰝚"; font.pixelSize: 48; color: Theme.fgDim }
            Image {
                anchors.fill: parent
                source: root.player?.trackArtUrl ?? ""
                fillMode: Image.PreserveAspectCrop
                sourceSize: Qt.size(288, 288)
                asynchronous: true
                opacity: status === Image.Ready ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: Theme.slow } }
            }
            MouseArea {
                anchors.fill: parent
                onClicked: { if (root.player?.canRaise) { root.player.raise(); Panel.close(); } }
                onWheel: w => Audio.set(Audio.sink, Audio.volume + (w.angleDelta.y > 0 ? 0.05 : -0.05))
            }
        }
    }

    Column {
        id: column
        anchors.left: stage.right; anchors.leftMargin: 16
        anchors.right: parent.right; anchors.rightMargin: 24
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8

        Column {
            width: parent.width
            spacing: 2
            Marquee { anchors.horizontalCenter: parent.horizontalCenter; maxWidth: parent.width; width: implicitWidth; text: root.player?.trackTitle || "Nothing playing"; font.pixelSize: 17; font.weight: Font.DemiBold }
            Marquee { anchors.horizontalCenter: parent.horizontalCenter; maxWidth: parent.width; width: implicitWidth; text: root.player?.trackArtist ?? ""; color: Theme.accent }
            Marquee { anchors.horizontalCenter: parent.horizontalCenter; maxWidth: parent.width; width: implicitWidth; text: root.player?.trackAlbum ?? ""; color: Theme.fgDim; font.pixelSize: 12 }
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 10
            IconButton {
                anchors.verticalCenter: parent.verticalCenter
                size: 32
                icon: "󰒟"
                tip: on ? "Shuffle on" : "Shuffle off"
                visible: root.player?.shuffleSupported ?? false
                on: root.player?.shuffle ?? false
                onClicked: root.player.shuffle = !root.player.shuffle
            }
            IconButton {
                anchors.verticalCenter: parent.verticalCenter
                icon: "󰒮"; size: 40; tip: "Previous"
                enabled: root.player?.canGoPrevious ?? false
                onClicked: root.player.previous()
            }
            IconButton {
                icon: Media.playing ? "󰏤" : "󰐊"; size: 52; filled: true
                tip: Media.playing ? "Pause" : "Play"
                enabled: root.player?.canTogglePlaying ?? false
                onClicked: root.player.togglePlaying()
            }
            IconButton {
                anchors.verticalCenter: parent.verticalCenter
                icon: "󰒭"; size: 40; tip: "Next"
                enabled: root.player?.canGoNext ?? false
                onClicked: root.player.next()
            }
            IconButton {
                anchors.verticalCenter: parent.verticalCenter
                size: 32
                visible: root.player?.loopSupported ?? false
                readonly property int mode: root.player?.loopState ?? 0
                // MprisLoopState: None 0, Track 1, Playlist 2
                icon: mode === 1 ? "󰑘" : "󰑖"
                tip: mode === 1 ? "Repeat track" : mode === 2 ? "Repeat all" : "Repeat off"
                on: mode !== 0
                onClicked: root.player.loopState = (mode + 2) % 3
            }
        }

        Column {
            width: parent.width
            visible: root.timed
            Slider {
                width: parent.width
                live: false
                enabled: root.player?.canSeek ?? false
                value: root.timed ? root.player.position / root.player.length : 0
                onMoved: v => root.player.position = v * root.player.length
            }
            Item {
                width: parent.width; height: 16
                Label { text: Media.time(root.player?.position ?? 0); color: Theme.fgDim; font.pixelSize: 11; font.features: ({ "tnum": 1 }) }
                Label { anchors.right: parent.right; text: Media.time(root.player?.length ?? 0); color: Theme.fgDim; font.pixelSize: 11; font.features: ({ "tnum": 1 }) }
            }
        }

        Row {
            width: parent.width
            spacing: 4
            IconButton {
                id: mute
                size: 30
                icon: Audio.icon
                tip: (Audio.sink?.audio?.muted ?? false) ? "Unmute" : "Mute"
                onClicked: Audio.toggleMute(Audio.sink)
            }
            Slider {
                width: parent.width - x
                anchors.verticalCenter: parent.verticalCenter
                value: Audio.volume
                onMoved: v => Audio.set(Audio.sink, v)
            }
        }

        Flow {
            width: parent.width
            spacing: 6
            visible: Media.players.length > 1
            Repeater {
                model: Media.players
                Chip {
                    required property var modelData
                    height: 28
                    active: modelData === root.player
                    Glyph { height: parent.height; text: modelData.isPlaying ? "󰐊" : "󰏤"; font.pixelSize: 12 }
                    Label { height: parent.height; text: modelData.identity }
                    onClicked: Media.chosen = modelData
                }
            }
        }
    }
}
