// Now playing: art, seek, transport, spectrum, and the other players.
import Quickshell.Widgets
import QtQuick
import QtQuick.Effects
import qs
import qs.components
import qs.services

Item {
    id: root
    implicitWidth: 440
    implicitHeight: column.implicitHeight + 32
    readonly property var player: Media.player

    // MPRIS positions are not pushed; ask while the panel is up
    Timer {
        interval: 200; repeat: true
        running: root.visible && Media.playing
        onTriggered: root.player.positionChanged()
    }

    // the cover, blurred into a wash behind everything
    Image {
        id: wash
        anchors.fill: parent
        source: root.player?.trackArtUrl ?? ""
        fillMode: Image.PreserveAspectCrop
        sourceSize: Qt.size(96, 96)
        visible: false
    }
    MultiEffect {
        anchors.fill: parent
        source: wash
        blurEnabled: true
        blur: 1.0
        blurMax: 64
        saturation: 0.2
        opacity: wash.status === Image.Ready ? 0.22 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.slow * 2 } }
        maskEnabled: true
        maskSource: washMask
    }
    Item {
        id: washMask
        anchors.fill: parent
        layer.enabled: true
        visible: false
        Rectangle { anchors.fill: parent; radius: Theme.radius + 4 }
    }

    Column {
        id: column
        x: 16; y: 16
        width: parent.width - 32
        spacing: 12

        Row {
            width: parent.width
            spacing: 16
            ClippingRectangle {
                width: 128; height: 128
                radius: Theme.radius
                color: Theme.tile
                scale: Media.playing ? 1 : 0.94
                Behavior on scale { NumberAnimation { duration: Theme.slow; easing.type: Easing.OutBack } }
                Glyph { anchors.centerIn: parent; text: "󰝚"; font.pixelSize: 44; color: Theme.fgDim }
                Image {
                    anchors.fill: parent
                    source: root.player?.trackArtUrl ?? ""
                    fillMode: Image.PreserveAspectCrop
                    sourceSize: Qt.size(384, 384)
                    asynchronous: true
                    opacity: status === Image.Ready ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: Theme.slow } }
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: { if (root.player?.canRaise) { root.player.raise(); Panel.close(); } }
                }
            }
            Column {
                width: parent.width - 144
                anchors.verticalCenter: parent.verticalCenter
                spacing: 4
                Swap {
                    width: parent.width
                    text: root.player?.trackTitle || "Nothing playing"
                    font.pixelSize: 17
                    font.weight: Font.DemiBold
                }
                Swap { width: parent.width; text: root.player?.trackArtist ?? ""; color: Theme.accent }
                Swap { width: parent.width; text: root.player?.trackAlbum ?? ""; color: Theme.fgDim; font.pixelSize: 12 }
                Label { width: parent.width; text: root.player?.identity ?? ""; color: Theme.fgDim; font.pixelSize: 11 }
            }
        }

        Spectrum {
            width: parent.width
            height: Media.playing ? 36 : 0
            clip: true
            count: 48
            barWidth: (width - spacing * (count - 1)) / count
            color: Qt.alpha(Theme.accent, 0.85)
            Behavior on height { Move {} }
        }

        Column {
            width: parent.width
            visible: (root.player?.lengthSupported ?? false) && root.player.length > 0
            Slider {
                width: parent.width
                live: false
                enabled: root.player?.canSeek ?? false
                value: root.player && root.player.length > 0 ? root.player.position / root.player.length : 0
                onMoved: v => root.player.position = v * root.player.length
            }
            Item {
                width: parent.width; height: 16
                Label { text: Media.time(root.player?.position ?? 0); color: Theme.fgDim; font.pixelSize: 11; font.features: ({ "tnum": 1 }) }
                Label { anchors.right: parent.right; text: Media.time(root.player?.length ?? 0); color: Theme.fgDim; font.pixelSize: 11; font.features: ({ "tnum": 1 }) }
            }
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 10
            IconButton {
                anchors.verticalCenter: parent.verticalCenter
                icon: "󰒟"
                visible: root.player?.shuffleSupported ?? false
                on: root.player?.shuffle ?? false
                onClicked: root.player.shuffle = !root.player.shuffle
            }
            IconButton {
                anchors.verticalCenter: parent.verticalCenter
                icon: "󰒮"; size: 44
                enabled: root.player?.canGoPrevious ?? false
                onClicked: root.player.previous()
            }
            IconButton {
                icon: Media.playing ? "󰏤" : "󰐊"
                size: 56; filled: true
                enabled: root.player?.canTogglePlaying ?? false
                onClicked: root.player.togglePlaying()
            }
            IconButton {
                anchors.verticalCenter: parent.verticalCenter
                icon: "󰒭"; size: 44
                enabled: root.player?.canGoNext ?? false
                onClicked: root.player.next()
            }
            IconButton {
                anchors.verticalCenter: parent.verticalCenter
                visible: root.player?.loopSupported ?? false
                readonly property int mode: root.player?.loopState ?? 0
                // MprisLoopState: None 0, Track 1, Playlist 2
                icon: mode === 1 ? "󰑘" : "󰑖"
                on: mode !== 0
                onClicked: root.player.loopState = (mode + 2) % 3
            }
        }

        Row {
            width: parent.width
            spacing: 6
            IconButton {
                icon: Audio.icon; size: 28
                anchors.verticalCenter: parent.verticalCenter
                onClicked: Audio.toggleMute(Audio.sink)
            }
            Slider {
                width: parent.width - 34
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
