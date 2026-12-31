// Tray, memory and the system chips: one pill, drawn by popups/StatusDock.qml.
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import QtQuick
import qs
import qs.components
import qs.services

Pill {
    id: root
    required property var bar

    readonly property var net: Networking.devices.values.find(d => d.connected) ?? null
    readonly property bool wifi: net?.type === DeviceType.Wifi
    readonly property var bt: Bluetooth.defaultAdapter
    readonly property var btConnected: Bluetooth.devices.values.filter(d => d.connected)

    function open(name, item) { Panel.toggle(name, bar.screen, bar.centre(item)); }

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
            property bool menuOpen: false
            function menu() {
                if (!modelData.hasMenu) return;
                if (menuOpen && Panel.popup === "menu") return Panel.close();
                AppMenu.openTray(modelData.menu);
                Panel.open("menu", root.bar.screen, entry.mapToItem(null, 0, 0).x);
                menuOpen = true;
            }
            Connections { target: Panel; function onPopupChanged() { if (Panel.popup !== "menu") entry.menuOpen = false; } }
            onClicked: mouse => {
                if (mouse.button === Qt.MiddleButton) modelData.secondaryActivate();
                else if (mouse.button === Qt.RightButton || modelData.onlyMenu) menu();
                else modelData.activate();
            }
            onWheel: step => modelData.scroll(step, false)
            onHoveredChanged: root.bar.hint(entry, hovered ? modelData.tooltipTitle || modelData.title : "")
        }
    }
    Rectangle {
        visible: SystemTray.items.values.length > 0
        anchors.verticalCenter: parent.verticalCenter
        width: 1; height: 14
        color: Theme.hairline
    }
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
    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: 1; height: 14
        color: Theme.hairline
    }
    Chip {
        id: volume
        padding: 6
        Glyph { height: parent.height; text: Audio.icon }
        onClicked: mouse => mouse.button === Qt.MiddleButton ? Audio.toggleMute(Audio.sink) : root.open("volume", volume)
        onWheel: step => Audio.set(Audio.sink, Audio.volume + step * 0.05)
        onHoveredChanged: root.bar.hint(volume, hovered
            ? (Audio.sink?.description ?? "") + " · " + (Audio.muted ? "muted" : Math.round(Audio.volume * 100) + "%") : "")
    }
    Chip {
        id: network
        padding: 6
        Glyph { height: parent.height; text: !root.net ? "󰲛" : root.wifi ? "󰖩" : "󰈀" }
        onClicked: root.open("network", network)
        onHoveredChanged: root.bar.hint(network, hovered ? (root.net ? root.net.name + " connected" : "Offline") : "")
    }
    Chip {
        id: bluetooth
        padding: 6
        visible: root.bt !== null
        Glyph { height: parent.height; text: !root.bt?.enabled ? "󰂲" : root.btConnected.length ? "󰂱" : "󰂯" }
        onClicked: root.open("bluetooth", bluetooth)
        onHoveredChanged: root.bar.hint(bluetooth, hovered
            ? (root.btConnected.map(d => d.name).join(", ") || (root.bt?.enabled ? "Bluetooth on" : "Bluetooth off")) : "")
    }
    Chip {
        id: control
        padding: 6
        active: Panel.popup === "control" && Panel.screen === root.bar.screen
        Glyph { height: parent.height; text: "󰒓" }
        onClicked: root.open("control", control)
        onHoveredChanged: root.bar.hint(control, hovered ? "Control centre" : "")
    }
    Chip {
        id: display
        padding: 6
        active: Panel.popup === "display" && Panel.screen === root.bar.screen
        Glyph { height: parent.height; text: "󰍹" }
        onClicked: root.open("display", display)
        onWheel: step => Display.nudge(step * 0.05, root.bar.screen.name)
        onHoveredChanged: root.bar.hint(display, hovered
            ? (Display.levels.length ? "Brightness " + Display.levels.map(l => Math.round(l.value * 100) + "%").join(" · ") : "Display") : "")
    }
    // on a battery-powered machine this chip is also the battery indicator
    Chip {
        id: power
        padding: 6
        active: Panel.popup === "power" && Panel.screen === root.bar.screen
        Glyph {
            height: parent.height
            visible: !Battery.present || Power.awake
            text: Power.awake ? "󰅶" : "󰐥"
            color: Power.awake ? Theme.accent : Theme.fg
        }
        Glyph {
            height: parent.height
            visible: Battery.present
            text: Battery.icon
            color: Battery.low ? Theme.negative : Battery.charging ? Theme.accent : Theme.fg
        }
        Label {
            height: parent.height
            visible: Battery.present
            text: Battery.percent + "%"
            font.pixelSize: 11; font.features: ({ "tnum": 1 })
            color: Battery.low ? Theme.negative : Theme.fg
        }
        onClicked: root.open("power", power)
        onHoveredChanged: root.bar.hint(power, !hovered ? ""
            : (Battery.present ? [Battery.percent + "%", Battery.status, Battery.estimate].filter(t => t).join(" · ")
                : "Power and sleep") + (Power.awake ? " · keeping awake" : ""))
    }
}
