// The right-hand pill and its panels as one surface. At rest it is a pill like
// the centre one; opened, it fills the screen's corner and grows left and down
// into the panel, one shape flaring into the top and right edges.
import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Shapes
import qs
import qs.bar
import qs.components
import qs.services

PanelWindow {
    id: dock
    required property var output
    screen: output
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore     // lies over the bar's strip
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "dock"         // KWin leaves docks unanimated
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    readonly property var tabs: [
        { name: "network", label: "Network", icon: "󰈀" },
        { name: "bluetooth", label: "Bluetooth", icon: "󰂯" },
        { name: "control", label: "Control", icon: "󰒓" },
        { name: "display", label: "Display", icon: "󰍹" },
        { name: "power", label: "Power", icon: "󰐥" }
    ]
    readonly property bool open: Panel.screen === output && tabs.some(t => t.name === Panel.popup)
    property int page: 0
    function follow() {
        const i = tabs.findIndex(t => t.name === Panel.popup);
        if (i >= 0) page = i;
    }
    Connections { target: Panel; function onPopupChanged() { dock.follow(); } }

    // what the bar's chips expect of the window they sit in
    readonly property real strip: Theme.barHeight + Theme.gap
    readonly property real tipY: strip + Theme.gap + 4
    function hint(item, text) { tooltip.show(item, text); }
    function centre(item) { return item.mapToItem(null, item.width / 2, 0).x; }
    Tooltip { id: tooltip; bar: dock }

    // ---- motion: 0 is the pill, 1 the open drawer
    property real spread: open ? 1 : 0
    Behavior on spread { Move {} }
    readonly property real panelWidth: 400
    readonly property real body: tabRow.height + pages.height + 6

    // ---- geometry, in whole pixels
    function mix(a, b, t) { return a + (b - a) * t; }
    readonly property real curve: Theme.barHeight / 2
    readonly property real pillRight: width - Theme.gap - 2
    readonly property real pillLeft: pillRight - chips.width
    readonly property real top: Math.round(Theme.gap * (1 - spread))
    readonly property real right: Math.round(mix(pillRight, width, spread))
    readonly property real left: Math.round(mix(pillLeft,
        Math.min(pillLeft - Theme.gap, width - panelWidth - 2 * Theme.gap), spread))
    readonly property real high: Math.round(body * spread)
    readonly property real bottom: strip + high
    readonly property real corner: mix(curve, 28, spread)        // lower left
    // corners that turn from the pill's (negative inward) into flares
    readonly property real startX: mix(curve, -curve, spread)    // upper left
    readonly property real tail: mix(-curve, curve, spread)      // lower right
    readonly property real edge: curve * (1 - spread)            // upper right

    function outline() {
        const k = 0.5523, q = 1 - k, c = corner, f = curve, y = top, L = left, R = right, B = bottom;
        return `M ${L + startX} ${y} C ${L + startX * q} ${y} ${L} ${y + f * q} ${L} ${y + f}`
            + ` L ${L} ${B - c} C ${L} ${B - c * q} ${L + c * q} ${B} ${L + c} ${B}`
            + ` L ${R - f} ${B} C ${R - f * q} ${B} ${R} ${B + tail * q} ${R} ${B + tail}`
            + ` L ${R} ${y + edge} C ${R} ${y + edge * q} ${R - edge * q} ${y} ${R - edge} ${y} Z`;
    }

    // closed, only the pill takes clicks; open, everything under the bar too
    mask: Region {
        x: dock.left; y: 0; width: dock.right - dock.left; height: dock.strip
        Region { x: 0; y: dock.strip; width: dock.width; height: dock.open ? dock.height - dock.strip : 0 }
    }

    // the outline again, as blur: the body, then each flare minus its circle
    BackgroundEffect.blurRegion: Region {
        x: dock.left; y: dock.top; width: dock.right - dock.left; height: dock.bottom - dock.top
        topLeftRadius: Math.max(0, dock.startX); topRightRadius: dock.edge
        bottomLeftRadius: dock.corner; bottomRightRadius: Math.max(0, -dock.tail)
        Region {
            id: upper
            readonly property real r: Math.max(0, -dock.startX)
            x: dock.left - r; y: dock.top; width: r; height: dock.curve
            Region {
                shape: RegionShape.Ellipse; intersection: Intersection.Subtract
                x: dock.left - 2 * upper.r; y: dock.top; width: 2 * upper.r; height: 2 * dock.curve
            }
        }
        Region {
            id: lower
            readonly property real r: Math.max(0, dock.tail)
            x: dock.right - dock.curve; y: dock.bottom; width: dock.curve; height: r
            Region {
                shape: RegionShape.Ellipse; intersection: Intersection.Subtract
                x: dock.right - 2 * dock.curve; y: dock.bottom; width: 2 * dock.curve; height: 2 * lower.r
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        enabled: dock.open
        acceptedButtons: Qt.AllButtons
        onPressed: Panel.close()
    }
    Shortcut { sequence: "Escape"; onActivated: Panel.close() }

    // starts beyond the screen's corner, so only the lower left is rounded
    Shadow {
        x: dock.left; y: -dock.corner
        width: dock.right - dock.left + dock.corner; height: dock.bottom + dock.corner
        radius: dock.corner
        opacity: dock.spread
        visible: dock.spread > 0
        // the flares, upper left and lower right, carried on past the screen
        cut: [
            Rectangle {
                color: "black"
                x: -width; width: Math.max(0, -dock.startX); height: dock.corner + dock.top
            },
            Rectangle {
                color: "black"
                x: dock.right - dock.left; y: dock.corner + dock.bottom
                width: dock.corner; height: Math.max(0, dock.tail)
            },
            Flare {
                x: -width; y: dock.corner + dock.top
                width: Math.max(0, -dock.startX); height: dock.curve
            },
            Flare {
                x: dock.right - dock.curve - dock.left; y: dock.corner + dock.bottom
                width: dock.curve; height: Math.max(0, dock.tail)
            }
        ]
    }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            fillColor: dock.open ? Theme.popup : Theme.panel
            strokeColor: Theme.hairline
            strokeWidth: 1
            Behavior on fillColor { Fade {} }
            PathSvg { path: dock.outline() }
        }
    }

    // below the header: laid out in place, revealed as the drawer grows
    Item {
        x: dock.left; y: dock.strip
        width: dock.right - dock.left; height: dock.high
        clip: true
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }

        Item {
            x: dock.width - width - Theme.gap - dock.left
            width: dock.panelWidth
            height: tabRow.height + pages.height
            opacity: dock.open ? 1 : 0
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: Theme.move } }

            Tabs {
                id: tabRow
                x: 8
                width: parent.width - 16
                tabs: dock.tabs
                page: dock.page
                settled: dock.spread === 1
            }

            // the pages sit side by side and slide
            Item {
                id: pages
                anchors.top: tabRow.bottom
                width: parent.width
                height: Math.min([network, bluetooth, control, display, power][dock.page].implicitHeight,
                    dock.height - dock.strip - tabRow.height - 3 * Theme.gap)
                clip: true
                Behavior on height { enabled: dock.spread === 1; Move {} }
                Row {
                    x: -dock.page * pages.width
                    Behavior on x { enabled: dock.spread === 1; Move {} }
                    NetworkPanel { id: network; width: pages.width }
                    BluetoothPanel { id: bluetooth; width: pages.width }
                    ControlPanel { id: control; width: pages.width }
                    DisplayPanel { id: display; width: pages.width; screenName: dock.output.name }
                    PowerPanel { id: power; width: pages.width }
                }
            }
        }
    }

    Status { id: chips; x: dock.pillLeft; y: Theme.gap; bar: dock; bare: true }
}
