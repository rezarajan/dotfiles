// Paired devices, and new ones while "search" is on.
import Quickshell
import Quickshell.Bluetooth
import QtQuick
import qs
import qs.components

Column {
    id: list
    property bool active: false
    spacing: 2

    readonly property var adapter: Bluetooth.defaultAdapter
    property bool searching: false
    property var pairing: null       // connect it once pairing succeeds

    readonly property var devices: Bluetooth.devices.values
        .filter(d => d.paired || (searching && d.deviceName))
        .slice().sort((a, b) => (b.connected - a.connected) || (b.paired - a.paired) || a.name.localeCompare(b.name))

    function search(on) {
        if (!adapter?.enabled) on = false;
        if (on === searching) return;
        searching = on;
        if (adapter) adapter.discovering = on;
    }
    onActiveChanged: if (!active) search(false)
    Component.onDestruction: search(false)

    function glyph(kind) {
        return kind.startsWith("audio") ? "󰋋" : kind.includes("mouse") ? "󰍽" : kind.includes("keyboard") ? "󰌌"
            : kind.includes("phone") ? "󰏲" : kind.includes("gaming") ? "󰊴" : "󰂯";
    }
    function pick(d) {
        if (d.connected) d.disconnect();
        else if (d.paired) d.connect();
        else { pairing = d; d.pair(); }          // KDE's agent asks for any PIN
    }
    Connections {
        target: list.pairing
        function onPairedChanged() {
            const d = list.pairing;
            if (!d.paired) return;
            d.trusted = true; d.connect();
            list.pairing = null;
        }
    }

    Item {
        width: list.width; height: 36
        Label { x: 12; height: parent.height; text: "Bluetooth"; color: Theme.fgDim; font.weight: Font.DemiBold }
        Row {
            anchors.right: parent.right; anchors.rightMargin: 6
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4
            IconButton {
                size: 30
                icon: "󰍉"
                on: list.searching
                enabled: list.adapter?.enabled ?? false
                tip: list.searching ? "Stop searching" : "Search for devices"
                onClicked: list.search(!list.searching)
            }
            IconButton {
                size: 30
                icon: list.adapter?.enabled ? "󰂯" : "󰂲"
                on: list.adapter?.enabled ?? false
                enabled: list.adapter !== null
                tip: list.adapter?.enabled ? "Turn Bluetooth off" : "Turn Bluetooth on"
                onClicked: { list.search(false); list.adapter.enabled = !list.adapter.enabled; }
            }
        }
    }
    Label {
        visible: !(list.adapter?.enabled ?? false) || !list.devices.length
        x: 12; height: 28
        text: !list.adapter ? "No adapter" : !list.adapter.enabled ? "Bluetooth is off"
            : list.searching ? "Searching…" : "No paired devices"
        color: Theme.fgDim
    }
    ListView {
        width: list.width
        height: Math.min(contentHeight, 232)
        visible: (list.adapter?.enabled ?? false) && count > 0
        clip: true
        spacing: 2
        boundsBehavior: Flickable.StopAtBounds
        model: ScriptModel { values: list.devices }
        add: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.move } }
        displaced: Transition { Move { property: "y" } }
        move: Transition { Move { property: "y" } }
        delegate: DeviceRow {
            required property var modelData
            width: ListView.view.width
            icon: list.glyph(modelData.icon ?? "")
            title: modelData.name
            detail: modelData.pairing ? "Pairing…"
                : modelData.state === BluetoothDeviceState.Connecting ? "Connecting…"
                : modelData.state === BluetoothDeviceState.Disconnecting ? "Disconnecting…"
                : modelData.connected ? "Connected" + (modelData.batteryAvailable ? " · " + Math.round(modelData.battery * 100) + "%" : "")
                : modelData.paired ? "Paired" : "Click to pair"
            current: modelData.connected
            busy: modelData.pairing || modelData.state === BluetoothDeviceState.Connecting
            forgettable: modelData.paired
            onClicked: list.pick(modelData)
            onForget: modelData.forget()
        }
    }
}
