// Incoming notifications, under the middle of the bar. Each drops out of it;
// the blur follows each card.
import Quickshell
import Quickshell.Wayland
import QtQuick
import qs
import qs.components
import qs.services

PanelWindow {
    id: window
    anchors { top: true }              // unanchored sideways: centred
    implicitWidth: 380
    implicitHeight: 640
    exclusiveZone: 0
    color: "transparent"
    // from the model, not list.count: an unmapped window never lays its list out
    visible: Notifs.toasts.length > 0 || leaving.running
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "acrylic-toasts"

    mask: Region { width: window.width; height: list.contentHeight }
    BackgroundEffect.blurRegion: Region { regions: blurs.instances }

    Variants {
        id: blurs
        model: [0, 1, 2, 3]
        Region {
            required property int modelData
            readonly property var card: list.cards[modelData] ?? null
            x: card ? card.x : 0
            y: card ? card.y - list.contentY : 0
            width: card ? card.width : 0
            height: card ? card.height : 0
            radius: Theme.radius
        }
    }

    // stay mapped while the last card slides away
    Timer { id: leaving; interval: Theme.slow }
    Connections { target: Notifs; function onToastsChanged() { if (!Notifs.toasts.length) leaving.restart(); } }

    ListView {
        id: list
        anchors.fill: parent
        interactive: false
        spacing: 8
        property var cards: []
        function collect() { cards = contentItem.children.filter(c => c.isToast); }
        // they step aside while a panel is open
        model: ScriptModel { values: Panel.popup === "" ? Notifs.toasts : [] }
        delegate: NotifCard {
            id: toast
            required property var modelData
            readonly property bool isToast: true
            width: ListView.view.width
            note: modelData
            toast: true
            Component.onCompleted: Qt.callLater(list.collect)
            Component.onDestruction: Qt.callLater(list.collect)
            onDismissed: modelData.dismiss()
            Timer {
                // seconds or milliseconds, the server reports either way
                readonly property real t: toast.note?.expireTimeout ?? 0
                interval: t > 0 ? (t < 1000 ? t * 1000 : t) : 6000
                running: !toast.hovered && toast.note?.urgency !== 2
                onTriggered: Notifs.hideToast(toast.note)
            }
        }
        add: Transition { Move { property: "y"; from: -120 } }
        remove: Transition {
            Move { property: "y"; to: -120 }
            NumberAnimation { property: "opacity"; to: 0; duration: Theme.move }
        }
        displaced: Transition { Move { properties: "x,y" } }
    }
}
