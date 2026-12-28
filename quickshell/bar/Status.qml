// Media, tray, memory and the system chips.
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import QtQuick
import qs
import qs.components
import qs.services

Row {
    id: root
    required property var bar
    spacing: Theme.gap
    height: Theme.barHeight

    readonly property var net: Networking.devices.values.find(d => d.connected) ?? null
    readonly property bool wifi: net?.type === DeviceType.Wifi
    readonly property var bt: Bluetooth.defaultAdapter
    readonly property var btConnected: Bluetooth.devices.values.filter(d => d.connected)

    function open(name, item) { Panel.toggle(name, bar.screen, bar.centre(item)); }

    Pill {
        visible: Media.player !== null
        Chip {
            id: media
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
            Swap {
                height: parent.height
                maxWidth: 220
                width: implicitWidth
                Behavior on width { Move {} }
                text: Media.player?.trackTitle || Media.player?.identity || ""
            }
            Spectrum {
                visible: Media.playing
                anchors.verticalCenter: parent.verticalCenter
                height: 16
                count: 16
                barWidth: 3
            }
            Glyph {
                visible: !Media.playing
                height: parent.height
                text: "󰏤"
                color: Theme.fgDim
            }
            Item { width: 2; height: 1 }
            onClicked: mouse => {
                if (mouse.button === Qt.MiddleButton) Media.player?.togglePlaying();
                else if (mouse.button === Qt.RightButton) Media.player?.next();
                else root.open("media", media);
            }
            onWheel: step => Audio.set(Audio.sink, Audio.volume + step * 0.05)
            onHoveredChanged: root.bar.hint(media, hovered
                ? [Media.player?.trackTitle, Media.player?.trackArtist].filter(s => s).join(" — ") : "")
        }
    }

    Pill {
        Repeater {
            model: SystemTray.items
            Chip {
                id: entry
                required property var modelData
                padding: 4
                IconImage {
                    anchors.verticalCenter: parent.verticalCenter
                    implicitSize: 18
                    source: entry.modelData.icon
                }
                function menu() {
                    const p = entry.mapToItem(null, 0, entry.height + Theme.gap);
                    modelData.display(root.bar, p.x, p.y);
                }
                onClicked: mouse => {
                    if (mouse.button === Qt.MiddleButton) modelData.secondaryActivate();
                    else if (mouse.button === Qt.RightButton || modelData.onlyMenu) menu();
                    else modelData.activate();
                }
                onWheel: step => modelData.scroll(step, false)
                onHoveredChanged: root.bar.hint(entry, hovered ? modelData.tooltipTitle || modelData.title : "")
            }
        }
    }

    Pill {
        Chip {
            id: memory
            Glyph { height: parent.height; text: "󰍛" }
            Graph {
                anchors.verticalCenter: parent.verticalCenter
                width: 36; height: 16
                values: Sys.memHistory
            }
            onClicked: root.open("control", memory)
            onHoveredChanged: root.bar.hint(memory, hovered
                ? "Memory " + Sys.memUsed.toFixed(1) + " / " + Sys.memTotal.toFixed(0) + " GiB · CPU "
                    + Math.round(Sys.cpu * 100) + "%" : "")
        }
    }

    Pill {
        Chip {
            id: volume
            padding: 6
            Glyph { height: parent.height; text: Audio.icon }
            onClicked: mouse => mouse.button === Qt.MiddleButton ? Audio.toggleMute(Audio.sink) : root.open("control", volume)
            onWheel: step => Audio.set(Audio.sink, Audio.volume + step * 0.05)
            onHoveredChanged: root.bar.hint(volume, hovered
                ? (Audio.sink?.description ?? "") + " · " + (Audio.muted ? "muted" : Math.round(Audio.volume * 100) + "%") : "")
        }
        Chip {
            id: network
            padding: 6
            Glyph { height: parent.height; text: !root.net ? "󰲛" : root.wifi ? "󰖩" : "󰈀" }
            onClicked: root.open("control", network)
            onHoveredChanged: root.bar.hint(network, hovered ? (root.net ? root.net.name + " connected" : "Offline") : "")
        }
        Chip {
            id: bluetooth
            padding: 6
            visible: root.bt !== null
            Glyph { height: parent.height; text: !root.bt?.enabled ? "󰂲" : root.btConnected.length ? "󰂱" : "󰂯" }
            onClicked: root.open("control", bluetooth)
            onHoveredChanged: root.bar.hint(bluetooth, hovered
                ? (root.btConnected.map(d => d.name).join(", ") || (root.bt?.enabled ? "Bluetooth on" : "Bluetooth off")) : "")
        }
        Chip {
            id: bell
            padding: 6
            active: Panel.popup === "notifications"
            Glyph {
                height: parent.height
                text: Notifs.dnd ? "󰂛" : Notifs.count ? "󱅫" : "󰂚"
                color: Notifs.count && !Notifs.dnd ? Theme.accent : Theme.fg
            }
            onClicked: mouse => mouse.button === Qt.MiddleButton ? Notifs.dnd = !Notifs.dnd : root.open("notifications", bell)
            onHoveredChanged: root.bar.hint(bell, hovered
                ? (Notifs.dnd ? "Do not disturb" : Notifs.count + " notifications") : "")
        }
        Chip {
            id: control
            padding: 6
            active: Panel.popup === "control"
            Glyph { height: parent.height; text: "󰒓" }
            onClicked: root.open("control", control)
        }
    }
}
