// The middle of the bar: a pill holding the clock while there is nothing to
// see. With something playing or a notification waiting it joins the top edge,
// the track left of the clock and the transport and bell right of it. Opened,
// the same shape grows down into a tabbed panel, so what was under the pointer
// stays there.
import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Shapes
import qs
import qs.bar
import qs.components
import qs.services

PanelWindow {
    id: hub
    required property var output
    screen: output
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore     // lies over the bar's strip
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "acrylic-hub"
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    readonly property var tabs: [
        { name: "media", label: "Media", icon: "󰝚" },
        { name: "calendar", label: "Calendar", icon: "󰃭" },
        { name: "notifications", label: "Notifications", icon: "󰂚" }
    ]
    readonly property bool open: Panel.screen === output && tabs.some(t => t.name === Panel.popup)
    property int page: 0
    function follow() {
        const i = tabs.findIndex(t => t.name === Panel.popup);
        if (i >= 0) page = i;
    }
    Connections { target: Panel; function onPopupChanged() { hub.follow(); } }

    // a paused player lingers, so the pause button does not vanish when pressed
    Timer { id: linger; interval: 30000 }
    Connections { target: Media; function onPlayingChanged() { if (!Media.playing) linger.restart(); } }
    readonly property bool sounding: Media.player !== null && (Media.playing || linger.running)
    readonly property bool busy: sounding || Notifs.count > 0

    // the same width either side of the clock keeps it centred
    readonly property real side: Math.max(track.visible ? track.width : 0,
        (transport.visible ? transport.width : 0) + (bell.visible ? bell.width : 0))
    property real extent: side
    Behavior on extent { Move {} }
    // header items come in once the island has grown far enough to hold them
    readonly property real arrived: side > 0 ? Math.max(0, Math.min(1, extent / side * 2 - 1)) : 0
    readonly property real cluster: clock.width + 2 * (extent + 10)
    readonly property real openWidth: 2 * Math.ceil(Math.max(680, clock.width + 2 * side + 44) / 2)
    // stops where the side pills do, so windows keep the same gap below it
    readonly property real strip: Theme.barHeight + Theme.gap
    readonly property real flare: 16                                 // shoulders into the edge
    Binding { target: Panel; property: "hubWidth"; value: hub.cluster + 2 * hub.flare }

    // Only opening and closing are animated. At rest the island is sized by its
    // contents directly, so it never trails behind them.
    property real spread: open ? 1 : 0
    Behavior on spread { Move {} }
    // 0: a floating pill. 1: joined to the top edge, shoulders flared into it.
    property real docked: busy || open ? 1 : 0
    Behavior on docked { Move {} }
    readonly property real top: Math.round(Theme.gap * (1 - docked))
    // how far a top corner reaches inward (the pill's radius) or outward (flare)
    readonly property real shoulder: flare * (1 - 2 * docked)
    readonly property real bodyWidth: cluster + (openWidth - cluster) * spread
    readonly property real bodyHeight: strip + (tabRow.height + pages.height + 14) * spread
    readonly property real corner: Theme.barHeight / 2 + 2 * docked + 10 * spread
    // whole pixels about a fixed centre: rounding edge and width separately
    // makes the far edge and the contents wobble while the island grows
    readonly property real half: Math.round(bodyWidth / 2)
    readonly property real span: 2 * half
    readonly property real left: Math.round(width / 2) - half

    // what the bar's chips expect of the window they sit in
    readonly property real tipY: strip + Theme.gap + 4
    function hint(item, text) { tooltip.show(item, text); }
    function centre(item) { return item.mapToItem(null, item.width / 2, 0).x; }
    Tooltip { id: tooltip; bar: hub }

    mask: Region { item: hub.open ? everywhere : island }
    Item { id: everywhere; anchors.fill: parent }
    // the shape, as blur: the body, plus each flare minus its quarter circle
    BackgroundEffect.blurRegion: Region {
        x: hub.left; y: hub.top
        width: hub.span; height: Math.round(hub.bodyHeight) - hub.top
        topLeftRadius: Math.max(0, hub.shoulder); topRightRadius: Math.max(0, hub.shoulder)
        bottomLeftRadius: hub.corner; bottomRightRadius: hub.corner
        Region {
            x: hub.left - width; y: 0; width: Math.max(0, -hub.shoulder); height: hub.flare
            Region {
                shape: RegionShape.Ellipse; intersection: Intersection.Subtract
                x: hub.left - width; y: 0; width: 2 * Math.max(0, -hub.shoulder); height: 2 * hub.flare
            }
        }
        Region {
            x: hub.left + hub.span; y: 0; width: Math.max(0, -hub.shoulder); height: hub.flare
            Region {
                shape: RegionShape.Ellipse; intersection: Intersection.Subtract
                x: hub.left + hub.span; y: 0; width: 2 * Math.max(0, -hub.shoulder); height: 2 * hub.flare
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        enabled: hub.open
        acceptedButtons: Qt.AllButtons
        onPressed: Panel.close()
    }
    Shortcut { sequence: "Escape"; onActivated: Panel.close() }

    // only once it drops: at rest the island is part of the bar. It starts above
    // the screen so that just the lower corners are rounded.
    Shadow {
        x: hub.left; y: -hub.corner
        width: hub.span; height: Math.round(hub.bodyHeight) + hub.corner
        radius: hub.corner
        opacity: hub.spread
        visible: hub.spread > 0
    }

    Item {
        id: island
        x: hub.left - hub.flare
        y: hub.top
        width: hub.span + 2 * hub.flare
        height: Math.round(hub.bodyHeight) - hub.top

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                id: outline
                readonly property real f: hub.flare
                readonly property real r: hub.corner
                readonly property real w: island.width
                readonly property real h: island.height
                fillColor: hub.open ? Theme.popup : Theme.panel
                strokeColor: Theme.hairline
                strokeWidth: 1
                Behavior on fillColor { Fade {} }
                // one outline for both shapes: each top corner is a quarter
                // circle about (flare, 0), turned inward or outward
                readonly property real a: hub.shoulder
                readonly property real k: 0.5523
                startX: outline.f + outline.a; startY: 0
                PathCubic {
                    control1X: outline.f + outline.a * (1 - outline.k); control1Y: 0
                    control2X: outline.f; control2Y: outline.f * (1 - outline.k)
                    x: outline.f; y: outline.f
                }
                PathLine { x: outline.f; y: outline.h - outline.r }
                PathArc { x: outline.f + outline.r; y: outline.h; radiusX: outline.r; radiusY: outline.r; direction: PathArc.Counterclockwise }
                PathLine { x: outline.w - outline.f - outline.r; y: outline.h }
                PathArc { x: outline.w - outline.f; y: outline.h - outline.r; radiusX: outline.r; radiusY: outline.r; direction: PathArc.Counterclockwise }
                PathLine { x: outline.w - outline.f; y: outline.f }
                PathCubic {
                    control1X: outline.w - outline.f; control1Y: outline.f * (1 - outline.k)
                    control2X: outline.w - outline.f - outline.a * (1 - outline.k); control2Y: 0
                    x: outline.w - outline.f - outline.a; y: 0
                }
                PathLine { x: outline.f + outline.a; y: 0 }
            }
        }

        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; enabled: hub.open }

        // below the header: laid out at the open width, revealed as it grows
        Item {
            x: hub.flare
            y: hub.strip - hub.top
            width: hub.span
            height: Math.max(0, parent.height - y)
            clip: true

            Item {
                width: hub.openWidth
                height: tabRow.height + pages.height
                anchors.horizontalCenter: parent.horizontalCenter
                opacity: hub.open ? 1 : 0
                visible: opacity > 0
                Behavior on opacity { NumberAnimation { duration: Theme.move } }

                Item {
                    id: tabRow
                    x: 20
                    width: parent.width - 40
                    height: 52
                    readonly property real cell: width / hub.tabs.length
                    Repeater {
                        model: hub.tabs
                        Item {
                            id: tab
                            required property var modelData
                            required property int index
                            readonly property bool current: hub.page === index
                            x: index * tabRow.cell
                            width: tabRow.cell; height: tabRow.height
                            Rectangle {
                                anchors.centerIn: parent
                                width: 110; height: 44; radius: Theme.radius
                                color: area.containsMouse ? Theme.tile : "transparent"
                                Behavior on color { Fade {} }
                            }
                            Column {
                                anchors.centerIn: parent
                                spacing: 2
                                Glyph { anchors.horizontalCenter: parent.horizontalCenter; text: tab.modelData.icon; font.pixelSize: 17; color: tab.current ? Theme.accent : Theme.fgDim }
                                Label { anchors.horizontalCenter: parent.horizontalCenter; text: tab.modelData.label; font.pixelSize: 11; color: tab.current ? Theme.accent : Theme.fgDim; font.weight: tab.current ? Font.DemiBold : Font.Normal }
                            }
                            MouseArea {
                                id: area
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: Panel.popup = tab.modelData.name
                                onWheel: w => Panel.popup = hub.tabs[Math.max(0, Math.min(hub.tabs.length - 1, hub.page + (w.angleDelta.y > 0 ? -1 : 1)))].name
                            }
                        }
                    }
                    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Theme.hairline }
                    Rectangle {
                        anchors.bottom: parent.bottom
                        x: hub.page * tabRow.cell + (tabRow.cell - width) / 2
                        width: 64; height: 3; topLeftRadius: 3; topRightRadius: 3
                        color: Theme.accent
                        // slide between tabs only; opening lands on the tab directly
                        Behavior on x { enabled: hub.spread === 1; Move {} }
                    }
                }

                // the pages sit side by side and slide
                Item {
                    id: pages
                    anchors.top: tabRow.bottom
                    width: parent.width
                    height: [media, calendar, notes][hub.page].implicitHeight
                    clip: true
                    Behavior on height { enabled: hub.spread === 1; Move {} }
                    Row {
                        x: -hub.page * pages.width
                        Behavior on x { enabled: hub.spread === 1; Move {} }
                        MediaPage { id: media; width: pages.width; active: hub.open && hub.page === 0 }
                        CalendarPage { id: calendar; width: pages.width }
                        NotifPanel { id: notes; width: pages.width }
                    }
                }
            }
        }
    }

    // the header: contents only, drawn on the island itself
    Clock { id: clock; y: Theme.gap; x: Math.round((hub.width - width) / 2); bar: hub; bare: true }
    // the media tab says all of this larger, so these step aside for it
    readonly property bool doubled: open && page === 0
    MediaTrack { id: track; y: Theme.gap; x: clock.x - width - 2; bar: hub; bare: true; visible: hub.sounding; opacity: hub.doubled ? 0 : hub.arrived; enabled: !hub.doubled }
    MediaTransport { id: transport; y: Theme.gap; x: clock.x + clock.width + 2; bar: hub; bare: true; visible: hub.sounding; opacity: hub.doubled ? 0 : hub.arrived; enabled: !hub.doubled }
    Pill {
        id: bell
        y: Theme.gap; x: clock.x + clock.width + 2 + (transport.visible ? transport.width : 0)
        bare: true
        visible: Notifs.count > 0 || Notifs.dnd
        opacity: hub.arrived
        Chip {
            id: bellChip
            padding: 8
            active: Panel.popup === "notifications"
            Glyph {
                height: parent.height
                text: Notifs.dnd ? "󰂛" : "󱅫"
                color: Notifs.dnd ? Theme.fg : Theme.accent
            }
            Label {
                height: parent.height
                visible: Notifs.count > 0
                text: Notifs.count
                font.weight: Font.DemiBold
                color: Notifs.dnd ? Theme.fg : Theme.accent
            }
            onClicked: mouse => mouse.button === Qt.MiddleButton ? Notifs.dnd = !Notifs.dnd : Panel.toggle("notifications", hub.screen, 0)
            onHoveredChanged: hub.hint(bellChip, hovered
                ? (Notifs.dnd ? "Do not disturb" : Notifs.count === 1 ? "1 notification" : Notifs.count + " notifications") : "")
        }
    }
}
