// The one popup surface. A single card travels between chips and morphs to
// fit each panel; clicking anywhere else, or Escape, rolls it back up.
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
    WlrLayershell.namespace: "acrylic-popup"
    // the menu must not steal focus from the window it belongs to
    WlrLayershell.keyboardFocus: open && Panel.popup !== "menu" ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    readonly property bool open: Panel.popup !== "" && Panel.screen === output
    property string shown: ""
    readonly property var sources: ({
        media: "MediaPanel.qml", control: "ControlPanel.qml", notifications: "NotifPanel.qml",
        calendar: "CalendarPanel.qml", menu: "MenuPanel.qml"
    })

    function sync() {
        if (!open || shown === Panel.popup) return;
        const morph = shown !== "" && card.height > 1;
        shown = Panel.popup;
        loader.source = sources[shown];
        if (morph) enter.restart();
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

    Rectangle {
        id: card
        readonly property real fullWidth: loader.item?.implicitWidth ?? 320
        readonly property real fullHeight: loader.item?.implicitHeight ?? 0
        // menus hang from their title's left edge, the rest centre on the chip
        x: Math.round(Math.max(Theme.gap + 2, Math.min(host.width - width - Theme.gap - 2,
            Panel.anchorX - (host.shown === "menu" ? 0 : width / 2))))
        y: host.open ? Theme.gap : 0
        width: fullWidth
        height: host.open ? Math.min(fullHeight, host.height - Theme.gap * 2) : 0
        radius: Theme.radius + 4
        color: Theme.popup
        border.width: height > 2 ? 1 : 0
        border.color: Theme.hairline
        clip: true

        Behavior on x { enabled: card.height > 1; Move {} }
        Behavior on y { Move {} }
        Behavior on width { enabled: card.height > 1; Move {} }
        Behavior on height { Move {} }

        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }

        Loader {
            id: loader
            width: card.fullWidth
            opacity: host.open ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Theme.move } }
            onLoaded: if (item && "host" in item) item.host = host
        }
        ParallelAnimation {
            id: enter
            NumberAnimation { target: loader; property: "opacity"; from: 0; to: 1; duration: Theme.slow }
            Move { target: loader; property: "y"; from: 14; to: 0 }
            onStopped: loader.opacity = Qt.binding(() => host.open ? 1 : 0)
        }
    }
}
