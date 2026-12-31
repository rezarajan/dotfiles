// Power: sleep and session, battery, keeping awake, performance profile.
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
    onShownChanged: if (shown) { Power.refresh(); Battery.refresh(); }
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

        // the battery: charge, what the charger is doing, and the limit
        Rectangle {
            visible: Battery.present
            width: parent.width
            height: battery.implicitHeight + 24
            radius: Theme.radius
            color: Theme.tile

            Column {
                id: battery
                x: 14; y: 12
                width: parent.width - 28
                spacing: 8

                Item {
                    width: parent.width; height: 34
                    Glyph {
                        id: batteryIcon
                        height: parent.height
                        text: Battery.icon
                        font.pixelSize: 22
                        color: Battery.low ? Theme.negative : Battery.charging ? Theme.accent : Theme.fg
                    }
                    Column {
                        anchors.left: batteryIcon.right; anchors.leftMargin: 12
                        anchors.right: charge.left
                        anchors.verticalCenter: parent.verticalCenter
                        Label { width: parent.width; text: Battery.status; font.weight: Font.DemiBold }
                        Label {
                            width: parent.width; visible: text !== ""
                            text: Battery.estimate; color: Theme.fgDim; font.pixelSize: 11
                        }
                    }
                    Label {
                        id: charge
                        anchors.right: parent.right; height: parent.height
                        text: Battery.percent + "%"
                        font.pixelSize: 18; font.features: ({ "tnum": 1 })
                    }
                }
                Rectangle {
                    width: parent.width; height: 6; radius: 3
                    color: Theme.tile
                    Rectangle {
                        width: Math.max(height, parent.width * Math.min(1, Battery.level))
                        height: parent.height; radius: 3
                        color: Battery.low ? Theme.negative : Theme.accent
                        Behavior on width { Move {} }
                    }
                    // where charging stops
                    Rectangle {
                        visible: Battery.limited
                        x: Math.round(parent.width * Battery.limit / 100) - 1
                        y: -3; width: 2; height: parent.height + 6; radius: 1
                        color: Theme.fgDim
                    }
                }
                Label {
                    visible: Battery.limited
                    text: "Charge limit " + Battery.limit + "%"
                    color: Theme.fgDim; font.pixelSize: 11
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
