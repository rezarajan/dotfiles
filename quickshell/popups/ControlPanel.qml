// Control centre: toggles, levels, devices, system load, session.
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Io
import Quickshell.Networking
import Quickshell.Services.Pipewire
import QtQuick
import qs
import qs.components
import qs.services

Item {
    id: root
    implicitWidth: 400
    implicitHeight: column.implicitHeight + 32
    property bool outputs: false
    property bool nightLight: false

    readonly property var net: Networking.devices.values.find(d => d.connected) ?? null
    readonly property var bt: Bluetooth.defaultAdapter

    // KDE-style expanding section; the bar chips open it directly
    readonly property bool shown: Panel.popup === "control"
    function expand(name) { Panel.section = Panel.section === name ? "" : name; }
    function run(cmd) { Quickshell.execDetached(cmd); Panel.close(); }
    function kcm(name) { run(["systemsettings", name]); }
    // KWin's own shortcut, so the state stays KWin's
    function toggleNight() {
        Quickshell.execDetached(["qdbus6", "org.kde.kglobalaccel", "/component/kwin",
            "org.kde.kglobalaccel.Component.invokeShortcut", "Toggle Night Color"]);
        probe.restart();
    }
    Timer { id: probe; interval: 400; onTriggered: night.running = true }
    Process {
        id: night
        running: true
        command: ["busctl", "--user", "get-property", "org.kde.KWin", "/org/kde/KWin/NightLight",
            "org.kde.KWin.NightLight", "inhibited", "enabled"]
        stdout: StdioCollector {
            onStreamFinished: root.nightLight = text.trim() === "b false\nb true"
        }
    }

    Column {
        id: column
        x: 16; y: 16
        width: parent.width - 32
        spacing: 12

        Grid {
            width: parent.width
            columns: 2
            spacing: 8
            readonly property real cell: (width - spacing) / 2

            Tile {
                width: parent.cell
                readonly property bool wired: root.net !== null && root.net.type !== DeviceType.Wifi
                icon: wired ? "󰈀" : Networking.wifiEnabled ? "󰖩" : "󰖪"
                title: wired ? "Ethernet" : "Wi-Fi"
                detail: root.net ? (root.net.networks?.values.find(n => n.connected)?.name ?? root.net.network?.name ?? root.net.name)
                    : Networking.wifiEnabled ? "Not connected" : "Off"
                on: wired || Networking.wifiEnabled
                expandable: true
                expanded: Panel.section === "network"
                onExpand: root.expand("network")
                onClicked: wired ? root.expand("network") : Networking.wifiEnabled = !Networking.wifiEnabled
            }
            Tile {
                width: parent.cell
                readonly property var linked: Bluetooth.devices.values.filter(d => d.connected)
                icon: root.bt?.enabled ? "󰂯" : "󰂲"
                title: "Bluetooth"
                detail: !root.bt ? "No adapter" : !root.bt.enabled ? "Off"
                    : linked.length ? linked.map(d => d.name).join(", ") : "On"
                on: root.bt?.enabled ?? false
                expandable: true
                expanded: Panel.section === "bluetooth"
                onExpand: root.expand("bluetooth")
                onClicked: if (root.bt) root.bt.enabled = !root.bt.enabled
            }
            Tile {
                width: parent.cell
                icon: Notifs.dnd ? "󰂛" : "󰂚"
                title: "Do not disturb"
                detail: Notifs.dnd ? "On" : "Off"
                on: Notifs.dnd
                onClicked: Notifs.dnd = !Notifs.dnd
            }
            Tile {
                width: parent.cell
                icon: Theme.dark ? "󰖔" : "󰖨"
                title: "Dark mode"
                detail: Theme.dark ? "On" : "Off"
                on: Theme.dark
                onClicked: Quickshell.execDetached(["plasma-apply-lookandfeel", "-a", Theme.otherLookAndFeel])
            }
            Tile {
                width: parent.cell
                icon: "󰛨"
                title: "Night light"
                detail: root.nightLight ? "On" : "Off"
                on: root.nightLight
                onClicked: root.toggleNight()
            }
            Tile {
                width: parent.cell
                readonly property bool muted: Audio.source?.audio?.muted ?? false
                icon: muted ? "󰍭" : "󰍬"
                title: "Microphone"
                detail: muted ? "Muted" : "Live"
                on: !muted
                onClicked: Audio.toggleMute(Audio.source)
            }
        }

        // the expanded list, between the toggles and the levels
        Item {
            width: parent.width
            height: Panel.section === "network" ? networks.implicitHeight
                : Panel.section === "bluetooth" ? devices.implicitHeight : 0
            visible: height > 0
            clip: true
            Behavior on height { Move {} }
            NetworkList {
                id: networks
                width: parent.width
                active: root.shown && Panel.section === "network"
                opacity: Panel.section === "network" ? 1 : 0
                visible: opacity > 0
                Behavior on opacity { NumberAnimation { duration: Theme.move } }
            }
            BluetoothList {
                id: devices
                width: parent.width
                active: root.shown && Panel.section === "bluetooth"
                opacity: Panel.section === "bluetooth" ? 1 : 0
                visible: opacity > 0
                Behavior on opacity { NumberAnimation { duration: Theme.move } }
            }
        }

        Column {
            width: parent.width
            spacing: 4
            Repeater {
                model: [
                    { node: Audio.sink, icon: Audio.icon },
                    { node: Audio.source, icon: (Audio.source?.audio?.muted ?? false) ? "󰍭" : "󰍬" }
                ]
                Row {
                    required property var modelData
                    required property int index
                    width: parent.width
                    spacing: 6
                    IconButton { icon: modelData.icon; size: 32; tip: (modelData.node?.audio?.muted ?? false) ? "Unmute" : "Mute"; onClicked: Audio.toggleMute(modelData.node) }
                    Slider {
                        width: parent.width - 76
                        anchors.verticalCenter: parent.verticalCenter
                        value: modelData.node?.audio?.volume ?? 0
                        onMoved: v => Audio.set(modelData.node, v)
                    }
                    IconButton {
                        size: 32
                        icon: "󰅀"
                        tip: "Output devices"
                        visible: index === 0
                        rotation: root.outputs ? 180 : 0
                        Behavior on rotation { Move {} }
                        onClicked: root.outputs = !root.outputs
                    }
                }
            }
            Item {
                width: parent.width
                height: root.outputs ? list.implicitHeight : 0
                clip: true
                Behavior on height { Move {} }
                Column {
                    id: list
                    width: parent.width
                    spacing: 2
                    Repeater {
                        model: Audio.sinks
                        Rectangle {
                            id: output
                            required property var modelData
                            readonly property bool current: modelData === Audio.sink
                            width: list.width; height: 32; radius: height / 2
                            color: area.containsMouse ? Theme.tileHover : current ? Theme.tile : "transparent"
                            Behavior on color { Fade {} }
                            Glyph { x: 10; height: parent.height; text: output.current ? "󰄬" : "󰓃"; color: output.current ? Theme.accent : Theme.fgDim }
                            Label { x: 34; width: parent.width - 44; height: parent.height; text: output.modelData.description }
                            MouseArea {
                                id: area
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: Pipewire.preferredDefaultAudioSink = output.modelData
                            }
                        }
                    }
                }
            }
        }

        Row {
            width: parent.width
            spacing: 8
            Repeater {
                model: [
                    { name: "CPU", value: Math.round(Sys.cpu * 100) + "%", history: Sys.cpuHistory },
                    { name: "Memory", value: Sys.memUsed.toFixed(1) + " GiB", history: Sys.memHistory }
                ]
                Rectangle {
                    required property var modelData
                    width: (parent.width - 8) / 2; height: 64
                    radius: Theme.radius
                    color: Theme.tile
                    Label { x: 12; y: 8; text: modelData.name; color: Theme.fgDim; font.pixelSize: 11 }
                    Label { anchors.right: parent.right; anchors.rightMargin: 12; y: 8; text: modelData.value; font.pixelSize: 11 }
                    Graph { x: 12; y: 28; width: parent.width - 24; height: 28; values: modelData.history }
                }
            }
        }

        Item {
            width: parent.width; height: 36
            Row {
                spacing: 4
                IconButton { tip: "System Settings"; icon: "󰒓"; onClicked: root.run(["systemsettings"]) }
                IconButton { tip: "Sound settings"; icon: "󰓃"; onClicked: root.kcm("kcm_pulseaudio") }
                IconButton { tip: "Bluetooth settings"; icon: "󰂯"; onClicked: root.kcm("kcm_bluetooth") }
                IconButton { tip: "Network settings"; icon: "󰖩"; onClicked: root.kcm("kcm_networkmanagement") }
            }
            Row {
                anchors.right: parent.right
                spacing: 4
                IconButton { tip: "Lock"; icon: "󰌾"; onClicked: root.run(["loginctl", "lock-session"]) }
                // Plasma's own confirmation screens
                IconButton { tip: "Log out"; icon: "󰍃"; onClicked: root.run(["qdbus6", "org.kde.LogoutPrompt", "/LogoutPrompt", "promptLogout"]) }
                IconButton { tip: "Restart"; icon: "󰜉"; onClicked: root.run(["qdbus6", "org.kde.LogoutPrompt", "/LogoutPrompt", "promptReboot"]) }
                IconButton { tip: "Shut down"; icon: "󰐥"; tint: Theme.negative; onClicked: root.run(["qdbus6", "org.kde.LogoutPrompt", "/LogoutPrompt", "promptShutDown"]) }
            }
        }
    }
}
