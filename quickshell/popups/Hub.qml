// The middle of the bar: one island hanging from the top edge, with the clock
// at true centre, the track left of it and the transport right. Opened, the
// same shape grows down into a tabbed panel, so what was under the pointer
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
        { name: "calendar", label: "Calendar", icon: "󰃭" }
    ]
    readonly property bool open: Panel.screen === output && tabs.some(t => t.name === Panel.popup)
    property int page: 0
    function follow() {
        const i = tabs.findIndex(t => t.name === Panel.popup);
        if (i >= 0) page = i;
    }
    Connections { target: Panel; function onPopupChanged() { hub.follow(); } }

    // the same width either side of the clock keeps it centred
    readonly property real side: Math.max(track.visible ? track.width : 0, transport.visible ? transport.width : 0)
    readonly property real cluster: clock.width + 2 * (side + 10)
    readonly property real openWidth: 2 * Math.ceil(Math.max(680, cluster + 24) / 2)
    // stops where the side pills do, so windows keep the same gap below it
    readonly property real strip: Theme.barHeight + Theme.gap
    readonly property real flare: 16                                 // shoulders into the edge
    Binding { target: Panel; property: "hubWidth"; value: hub.cluster + 2 * hub.flare }

    // Only opening and closing are animated. At rest the island is sized by its
    // contents directly, so it never trails behind a title that changes width.
    property real spread: open ? 1 : 0
    Behavior on spread { Move {} }
    readonly property real bodyWidth: cluster + (openWidth - cluster) * spread
    readonly property real bodyHeight: strip + (tabRow.height + pages.height + 14) * spread
    readonly property real corner: 18 + 10 * spread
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
    // the shape, as blur: the body, plus each shoulder minus its quarter circle
    BackgroundEffect.blurRegion: Region {
        x: hub.left; y: 0
        width: hub.span; height: Math.round(hub.bodyHeight)
        bottomLeftRadius: hub.corner; bottomRightRadius: hub.corner
        Region {
            x: hub.left - hub.flare; y: 0; width: hub.flare; height: hub.flare
            Region {
                shape: RegionShape.Ellipse; intersection: Intersection.Subtract
                x: hub.left - 2 * hub.flare; y: 0; width: 2 * hub.flare; height: 2 * hub.flare
            }
        }
        Region {
            x: hub.left + hub.span; y: 0; width: hub.flare; height: hub.flare
            Region {
                shape: RegionShape.Ellipse; intersection: Intersection.Subtract
                x: hub.left + hub.span; y: 0; width: 2 * hub.flare; height: 2 * hub.flare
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
        width: hub.span + 2 * hub.flare
        height: Math.round(hub.bodyHeight)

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
                startX: 0; startY: 0       // the top edge stays unstroked
                PathArc { x: outline.f; y: outline.f; radiusX: outline.f; radiusY: outline.f }
                PathLine { x: outline.f; y: outline.h - outline.r }
                PathArc { x: outline.f + outline.r; y: outline.h; radiusX: outline.r; radiusY: outline.r; direction: PathArc.Counterclockwise }
                PathLine { x: outline.w - outline.f - outline.r; y: outline.h }
                PathArc { x: outline.w - outline.f; y: outline.h - outline.r; radiusX: outline.r; radiusY: outline.r; direction: PathArc.Counterclockwise }
                PathLine { x: outline.w - outline.f; y: outline.f }
                PathArc { x: outline.w; y: 0; radiusX: outline.f; radiusY: outline.f }
            }
        }

        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; enabled: hub.open }

        // below the header: laid out at the open width, revealed as it grows
        Item {
            x: hub.flare
            y: hub.strip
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
                                onWheel: w => Panel.popup = hub.tabs[w.angleDelta.y > 0 ? 0 : 1].name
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
                    height: [media, calendar][hub.page].implicitHeight
                    clip: true
                    Behavior on height { enabled: hub.spread === 1; Move {} }
                    Row {
                        x: -hub.page * pages.width
                        Behavior on x { enabled: hub.spread === 1; Move {} }
                        MediaPage { id: media; width: pages.width; active: hub.open && hub.page === 0 }
                        CalendarPage { id: calendar; width: pages.width }
                    }
                }
            }
        }
    }

    // the header: contents only, drawn on the island itself
    Clock { id: clock; y: Theme.gap; x: Math.round((hub.width - width) / 2); bar: hub; bare: true }
    // the media tab says all of this larger, so these step aside for it
    readonly property bool doubled: open && page === 0
    MediaTrack { id: track; y: Theme.gap; x: clock.x - width - 2; bar: hub; bare: true; opacity: hub.doubled ? 0 : 1; enabled: !hub.doubled; Behavior on opacity { NumberAnimation { duration: Theme.move } } }
    MediaTransport { id: transport; y: Theme.gap; x: clock.x + clock.width + 2; bar: hub; bare: true; opacity: hub.doubled ? 0 : 1; enabled: !hub.doubled; Behavior on opacity { NumberAnimation { duration: Theme.move } } }
}
