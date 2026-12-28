// Power: sleep and session, keeping awake, performance profile.
import Quickshell
import Quickshell.Services.UPower
import QtQuick
import qs
import qs.components
import qs.services

Item {
    id: root
    implicitWidth: 400
    implicitHeight: column.implicitHeight + 32

    readonly property bool shown: Panel.popup === "power"
    onShownChanged: if (shown) Power.refresh()
    Timer { interval: 3000; repeat: true; running: root.shown; onTriggered: Power.refresh() }

    function run(cmd) { Quickshell.execDetached(cmd); Panel.close(); }
    // Plasma's own confirmation screens
    function prompt(what) { run(["busctl", "--user", "call", "org.kde.LogoutPrompt", "/LogoutPrompt",
        "org.kde.LogoutPrompt", "prompt" + what]); }

    Column {
        id: column
        x: 16; y: 16
        width: parent.width - 32
        spacing: 12

        Row {
            width: parent.width
            Repeater {
                model: [
                    { label: "Sleep", icon: "󰤄", run: () => root.run(["systemctl", "suspend"]) },
                    { label: "Lock", icon: "󰌾", run: () => root.run(["loginctl", "lock-session"]) },
                    { label: "Log out", icon: "󰍃", run: () => root.prompt("Logout") },
                    { label: "Restart", icon: "󰜉", run: () => root.prompt("Reboot") },
                    { label: "Shut down", icon: "󰐥", run: () => root.prompt("ShutDown"), danger: true }
                ]
                Column {
                    id: action
                    required property var modelData
                    width: column.width / 5
                    spacing: 4
                    IconButton {
                        anchors.horizontalCenter: parent.horizontalCenter
                        size: 48
                        icon: action.modelData.icon
                        tint: action.modelData.danger ? Theme.negative : Theme.fg
                        color: hovered ? Theme.tileHover : Theme.tile
                        onClicked: action.modelData.run()
                    }
                    Label { anchors.horizontalCenter: parent.horizontalCenter; text: action.modelData.label; font.pixelSize: 11 }
                }
            }
        }

        Tile {
            width: parent.width
            icon: Power.awake ? "󰅶" : "󰾪"
            title: "Keep awake"
            detail: Power.awake ? "Sleep and screen locking blocked"
                : Power.blockers.length ? "Blocked by " + [...new Set(Power.blockers.map(b => b.app))].join(", ")
                : "Off"
            on: Power.awake
            onClicked: Power.awake = !Power.awake
        }

        Label { text: "Performance"; color: Theme.fgDim; font.pixelSize: 11 }
        Segments {
            width: parent.width
            choices: [
                { label: "Power saver", icon: "󰌪", value: PowerProfile.PowerSaver },
                { label: "Balanced", icon: "󰗑", value: PowerProfile.Balanced },
                { label: "Performance", icon: "󰓅", value: PowerProfile.Performance }
            ].filter(c => c.value !== PowerProfile.Performance || PowerProfiles.hasPerformanceProfile)
            current: PowerProfiles.profile
            onPicked: p => PowerProfiles.profile = p
        }
        Label {
            visible: PowerProfiles.degradationReason !== PerformanceDegradationReason.None
            text: "Performance is limited: " + (PowerProfiles.degradationReason === PerformanceDegradationReason.HighTemperature ? "high temperature" : "laptop on lap")
            color: Theme.negative; font.pixelSize: 11
        }
    }
}
