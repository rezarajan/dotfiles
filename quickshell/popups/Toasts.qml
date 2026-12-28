// Incoming notifications, under the middle of the bar. A few show in full; the
// rest wait behind the last of them as a deck of cards. Hovering fans the deck
// a little, clicking it deals the cards out. Cards only grow and move within
// the window, and the blur follows each one.
import Quickshell
import Quickshell.Wayland
import QtQuick
import qs
import qs.components
import qs.services

PanelWindow {
    id: window
    anchors { top: true }              // unanchored sideways: centred
    readonly property int side: 24                  // room for the shadows
    implicitWidth: 408
    implicitHeight: 720
    exclusiveZone: 0
    color: "transparent"
    visible: shown.length > 0 || leaving.running
    WlrLayershell.layer: WlrLayer.Overlay
    // KWin reads the window type from this. As "dock" it is left alone; anything
    // it takes for a normal window it scales in from the centre of the screen.
    WlrLayershell.namespace: "dock"

    // they step aside while a panel is open
    readonly property var shown: Panel.popup === "" ? Notifs.toasts : []
    readonly property int limit: 3                  // cards shown in full
    readonly property bool stacked: !expanded && shown.length > limit
    property bool expanded: false
    readonly property bool hovering: hover.hovered
    readonly property real peek: hovering ? 16 : 7  // how far a deck card shows
    property bool had: false
    onShownChanged: {
        if (shown.length) had = true;
        else if (had) { had = false; expanded = false; leaving.restart(); }
    }

    Timer { id: leaving; interval: Theme.slow }
    Timer { interval: 1500; running: window.expanded && !window.hovering; onTriggered: window.expanded = false }

    // where every card belongs: {y, h, depth}, depth > 0 being in the deck
    property int revision: 0
    readonly property var layout: {
        revision;
        const out = [];
        let y = 0, bottom = 0;
        for (let i = 0; i < cards.count; i++) {
            const card = cards.itemAt(i);
            if (!card) continue;
            if (!stacked || i < limit) {
                const h = card.implicitHeight * card.reveal;
                out.push({ y: y, h: h, depth: 0 });
                bottom = y + h;
                y = bottom + 8 * card.reveal;
            } else {
                const front = out[limit - 1], depth = i - limit + 1;
                const down = Math.min(depth, 2) * peek;
                out.push({ y: front.y + down, h: front.h, depth: depth });
                bottom = Math.max(bottom, front.y + front.h + down);
            }
        }
        return { slots: out, bottom: bottom };
    }
    readonly property bool footed: expanded || stacked
    readonly property real total: layout.bottom + (footed ? 36 : 0)

    mask: Region { width: window.width; height: Math.min(window.total, window.height) }
    // one region per card, the last one for the footer pill
    BackgroundEffect.blurRegion: Region { regions: blurs.instances }
    Variants {
        id: blurs
        model: [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12]
        Region {
            required property int modelData
            readonly property var card: {
                window.revision;
                if (modelData === 12) return footer;
                return modelData < cards.count ? cards.itemAt(modelData) : null;
            }
            readonly property bool on: card !== null && card.visible && card.opacity > 0
            x: on ? card.x : 0
            y: on ? card.y - flick.contentY : 0
            width: on ? card.width : 0
            height: on ? card.height : 0
            radius: modelData === 12 ? footer.radius : Theme.radius
        }
    }

    Flickable {
        id: flick
        width: parent.width
        height: window.total > 0 ? Math.min(window.total + window.side, window.height) : 0
        contentHeight: window.total + window.side
        boundsBehavior: Flickable.StopAtBounds
        interactive: window.expanded && window.total + window.side > window.height
        clip: true
        HoverHandler { id: hover }

        Repeater {
            model: cards.count
            Shadow {
                required property int index
                readonly property var card: { window.revision; return cards.itemAt(index); }
                z: -100                             // behind the whole stack
                x: card?.x ?? 0; y: card?.y ?? 0
                width: card?.width ?? 0; height: card?.height ?? 0
                opacity: card?.opacity ?? 0
                visible: height > 1
            }
        }
        Shadow {
            z: -100
            x: footer.x; y: footer.y; width: footer.width; height: footer.height
            radius: footer.radius
            visible: footer.visible
        }

        Repeater {
            id: cards
            model: ScriptModel { values: window.shown }
            onItemAdded: window.revision++
            onItemRemoved: window.revision++
            delegate: NotifCard {
                id: toast
                required property var modelData
                required property int index
                readonly property var slot: window.layout.slots[index] ?? ({ y: 0, h: implicitHeight, depth: 0 })
                note: modelData
                toast: true
                deck: window.stacked && index >= window.limit - 1
                contentOpacity: slot.depth ? 0 : 1
                z: -index

                x: window.side + 12 * Math.min(slot.depth, 2)
                width: window.width - 2 * x
                y: slot.y
                height: slot.h
                opacity: slot.depth > 2 ? 0 : reveal
                Behavior on y { Move {} }
                Behavior on x { Move {} }
                Behavior on width { Move {} }
                Behavior on height { enabled: toast.reveal === 1; Move {} }
                Behavior on contentOpacity { NumberAnimation { duration: Theme.move } }

                reveal: 0
                Component.onCompleted: enter.start()
                Move { id: enter; target: toast; property: "reveal"; to: 1 }
                SequentialAnimation {
                    id: exit
                    property bool forget: false     // drop from history too
                    Move { target: toast; property: "reveal"; to: 0 }
                    ScriptAction { script: exit.forget ? toast.modelData.dismiss() : Notifs.hideToast(toast.modelData) }
                }
                function leave(forget) { enter.stop(); exit.forget = forget; exit.start(); }

                onDismissed: leave(true)
                onExpandRequested: window.expanded = true
                Timer {
                    // seconds or milliseconds, the server reports either way.
                    // 0 means persistent (KDE's network login notice): stay.
                    readonly property real t: toast.note?.expireTimeout ?? 0
                    interval: t > 0 ? (t < 1000 ? t * 1000 : t) : 6000
                    // cards in the deck wait their turn
                    running: t !== 0 && !window.hovering && !window.expanded && toast.slot.depth === 0 && toast.note?.urgency !== 2
                    onTriggered: toast.leave(false)
                }
            }
        }

        // what the deck holds, or the way back out of it
        Rectangle {
            id: footer
            visible: window.footed && window.shown.length > 0
            anchors.horizontalCenter: parent.horizontalCenter
            y: window.layout.bottom + 8
            width: actions.width + 8; height: 28; radius: 14
            color: Theme.popup
            border.width: 1
            border.color: Theme.hairline
            Behavior on y { Move {} }
            Behavior on width { Move {} }
            Row {
                id: actions
                x: 4; y: 2
                Chip {
                    height: 24; padding: 10
                    Label { height: parent.height; font.pixelSize: 12; text: window.expanded ? "Show less" : "+" + (window.shown.length - window.limit) + " more" }
                    onClicked: window.expanded = !window.expanded
                }
                Chip {
                    height: 24; padding: 10
                    visible: window.expanded
                    Label { height: parent.height; font.pixelSize: 12; text: "Hide all" }
                    onClicked: Notifs.toasts = []
                }
            }
        }
    }
}
