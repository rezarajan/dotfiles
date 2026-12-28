// Wired links and Wi-Fi networks; scans only while it is on screen.
import Quickshell
import Quickshell.Networking
import QtQuick
import qs
import qs.components

Column {
    id: list
    property bool active: false
    spacing: 2

    readonly property var wired: Networking.devices.values.filter(d => d.type === DeviceType.Wired)
    readonly property var wifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var networks: (wifi?.networks?.values ?? []).filter(n => n.name)
        .slice().sort((a, b) => (b.connected - a.connected) || (b.known - a.known) || (b.signalStrength - a.signalStrength))
    property var asking: null        // the network waiting for its password

    Binding { target: list.wifi; property: "scannerEnabled"; value: list.active && Networking.wifiEnabled; when: list.wifi !== null }
    onActiveChanged: if (!active) asking = null

    function enterprise(n) {
        return [WifiSecurityType.Wpa2Eap, WifiSecurityType.WpaEap, WifiSecurityType.Wpa3SuiteB192,
            WifiSecurityType.DynamicWep, WifiSecurityType.Leap].includes(n.security);
    }
    function open_(n) { return n.security === WifiSecurityType.Open || n.security === WifiSecurityType.Owe; }
    function pick(n) {
        if (n.connected) n.disconnect();
        else if (n.known || open_(n)) n.connect();
        else if (enterprise(n)) { Quickshell.execDetached(["systemsettings", "kcm_networkmanagement"]); Panel.close(); }
        else asking = asking === n ? null : n;
    }

    Repeater {
        model: list.wired
        DeviceRow {
            required property var modelData
            width: list.width
            icon: "󰈀"
            title: modelData.network?.name ?? modelData.name
            detail: modelData.connected ? "Connected · " + modelData.name : modelData.hasLink ? "Not connected" : "Cable unplugged"
            current: modelData.connected
            onClicked: modelData.connected ? modelData.network?.disconnect() : modelData.network?.connect()
        }
    }

    Item {
        width: list.width; height: 36
        visible: list.wifi !== null
        Label { x: 12; height: parent.height; text: "Wi-Fi"; color: Theme.fgDim; font.weight: Font.DemiBold }
        IconButton {
            anchors.right: parent.right; anchors.rightMargin: 6
            anchors.verticalCenter: parent.verticalCenter
            size: 30
            icon: Networking.wifiEnabled ? "󰖩" : "󰖪"
            on: Networking.wifiEnabled
            tip: Networking.wifiEnabled ? "Turn Wi-Fi off" : "Turn Wi-Fi on"
            enabled: Networking.wifiHardwareEnabled
            onClicked: Networking.wifiEnabled = !Networking.wifiEnabled
        }
    }
    Label {
        visible: list.wifi !== null && (!Networking.wifiEnabled || !list.networks.length)
        x: 12; height: 28
        text: !Networking.wifiEnabled ? "Wi-Fi is off" : "Searching…"
        color: Theme.fgDim
    }

    ListView {
        width: list.width
        height: Math.min(contentHeight, 232)
        visible: Networking.wifiEnabled && count > 0
        clip: true
        spacing: 2
        boundsBehavior: Flickable.StopAtBounds
        model: ScriptModel { values: list.networks }
        add: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.move } }
        displaced: Transition { Move { property: "y" } }
        move: Transition { Move { property: "y" } }

        delegate: Column {
            id: entry
            required property var modelData
            readonly property bool asking: list.asking === modelData
            property bool failed: false
            width: ListView.view.width

            Connections {
                target: entry.modelData
                function onConnectionFailed() { entry.failed = true; list.asking = entry.modelData; }
            }
            DeviceRow {
                width: parent.width
                readonly property real s: entry.modelData.signalStrength
                icon: s > 0.75 ? "󰤨" : s > 0.5 ? "󰤥" : s > 0.25 ? "󰤢" : "󰤟"
                title: entry.modelData.name
                detail: entry.modelData.state === ConnectionState.Connecting ? "Connecting…"
                    : entry.modelData.connected ? "Connected"
                    : entry.failed ? "Could not connect"
                    : entry.modelData.known ? "Saved"
                    : list.open_(entry.modelData) ? "Open" : "Secured"
                current: entry.modelData.connected
                busy: entry.modelData.stateChanging
                forgettable: entry.modelData.known
                onClicked: { entry.failed = false; list.pick(entry.modelData); }
                onForget: entry.modelData.forget()
            }
            Item {
                width: parent.width
                height: entry.asking ? 42 : 0
                clip: true
                Behavior on height { Move {} }
                Rectangle {
                    x: 40; y: 4; width: parent.width - 48; height: 34
                    radius: height / 2
                    color: Theme.tile
                    border.width: 1; border.color: password.activeFocus ? Theme.accent : Theme.hairline
                    TextInput {
                        id: password
                        anchors.fill: parent
                        anchors.leftMargin: 14; anchors.rightMargin: 14
                        verticalAlignment: TextInput.AlignVCenter
                        echoMode: TextInput.Password
                        color: Theme.fg
                        font.family: Theme.font; font.pixelSize: Theme.fontSize
                        clip: true
                        onAccepted: {
                            if (text.length < 8) return;       // WPA's minimum
                            entry.failed = false;
                            entry.modelData.connectWithPsk(text);
                            text = ""; list.asking = null;
                        }
                        Label { height: parent.height; visible: password.text === ""; text: "Password, then Enter"; color: Theme.fgDim }
                    }
                }
                Connections { target: entry; function onAskingChanged() { if (entry.asking) password.forceActiveFocus(); else password.text = ""; } }
            }
        }
    }
}
