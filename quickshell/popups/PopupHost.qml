// The one popup surface. A single card unrolls from the bar under the chip that opened it; clicking anywhere else, or Escape, rolls it back up.
import Quickshell
import Quickshell.Wayland
import QtQuick
import qs
import qs.components
import qs.services

PanelWindow {
    id: host
    // compared by our own property: the window's `screen` re-notifies as it maps
    required property var output
    screen: output
    anchors { top: true; bottom: true; left: true; right: true }
    exclusiveZone: 0                       // starts under the bar
    color: "transparent"
    visible: open || card.height > 0.5
    WlrLayershell.layer: WlrLayer.Overlay
    // KWin reads the window type from this. As "dock" it is left alone; anything
    // it takes for a normal window it scales in from the centre of the screen.
    WlrLayershell.namespace: "dock"
    // the menu must not steal focus from the window it belongs to
    WlrLayershell.keyboardFocus: open && Panel.popup !== "menu" ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    // media and calendar belong to Hub.qml
    readonly property bool open: sources[Panel.popup] !== undefined && Panel.screen === output
    property string shown: ""
    readonly property var sources: ({
        control: "ControlPanel.qml", volume: "VolumePanel.qml", network: "NetworkPanel.qml",
        bluetooth: "BluetoothPanel.qml", notifications: "NotifPanel.qml", menu: "MenuPanel.qml"
    })

    function sync() {
        if (!open || shown === Panel.popup) return;
        const morph = shown !== "" && card.height > 1;
        // every panel comes down out of the bar, also when it replaces another
        card.snap = true;
        shown = Panel.popup;
        loader.source = sources[shown];
        card.snap = false;
        if (morph) unroll.restart();
    }
    onOpenChanged: Qt.callLater(sync)
    Connections { target: Panel; function onPopupChanged() { Qt.callLater(host.sync); } }

    mask: Region { item: open ? everywhere : card }
    Item { id: everywhere; anchors.fill: parent }
    BackgroundEffect.blurRegion: Region { item: card; radius: Theme.radius + 4 }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onPressed: Panel.close()
    }
    Shortcut { sequence: "Escape"; onActivated: Panel.close() }

    Shadow {
        x: card.x; y: card.y; width: card.width; height: card.height
        radius: card.radius
        visible: card.height > 1
    }

    Rectangle {
        id: card
        readonly property real fullWidth: loader.item?.implicitWidth ?? 320
        readonly property real fullHeight: loader.item?.implicitHeight ?? 0
        // menus hang from their title's left edge, the rest from their chip
        x: Math.round(Math.max(Theme.gap + 2, Math.min(host.width - width - Theme.gap - 2,
            Panel.anchorX - (host.shown === "menu" ? 0 : width / 2))))
        y: host.open ? 0 : -Theme.gap
        width: fullWidth
        // A panel unrolls straight down from the bar, in place. `reveal` is
        // open/closed, `body` the panel's height, `drop` replays the unroll when
        // one panel replaces another.
        property real drop: 1
        property bool snap: false
        property real body: Math.min(fullHeight, host.height - Theme.gap * 2)
        property real reveal: host.open ? 1 : 0
        readonly property bool glides: reveal === 1 && !snap && Panel.popup === host.shown
        Behavior on x { enabled: card.glides; Move {} }
        Behavior on width { enabled: card.glides; Move {} }
        Behavior on body { enabled: card.glides; Move {} }
        Behavior on reveal { Move {} }
        height: Math.round(body * reveal * drop)
        radius: Theme.radius + 4
        color: Theme.popup
        border.width: height > 2 ? 1 : 0
        border.color: Theme.hairline
        clip: true

        Behavior on y { Move {} }

        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }

        Loader {
            id: loader
            width: card.fullWidth
            opacity: host.open ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Theme.move } }
            onLoaded: if (item && "host" in item) item.host = host
        }
        Move { id: unroll; target: card; property: "drop"; from: 0; to: 1 }
    }
}
