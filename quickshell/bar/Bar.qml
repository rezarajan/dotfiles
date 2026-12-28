// Floating islands: desktops/window/menu and tray/status. The middle is
// popups/Hub.qml, a window of its own so it can grow out of the bar.
import Quickshell
import Quickshell.Wayland
import QtQuick
import qs
import qs.components
import qs.services

PanelWindow {
    id: barWindow
    anchors { top: true; left: true; right: true }
    implicitHeight: Theme.barHeight + 2 * Theme.gap   // gap above and below
    exclusiveZone: implicitHeight
    color: "transparent"
    WlrLayershell.namespace: "acrylic-bar"

    BackgroundEffect.blurRegion: Region {
        Region { item: left; radius: Theme.barHeight / 2 }
        Region { item: right; radius: Theme.barHeight / 2 }
    }

    Workspaces { id: left; x: Theme.gap + 2; y: Theme.gap; bar: barWindow; maxWidth: (barWindow.width - Panel.hubWidth) / 2 - x - 12 }
    Status { id: right; y: Theme.gap; anchors.right: parent.right; anchors.rightMargin: Theme.gap + 2; bar: barWindow }

    Tooltip { id: tooltip; bar: barWindow }
    function hint(item, text) { tooltip.show(item, text); }
    // centre of an item, in screen coordinates
    function centre(item) { return item.mapToItem(null, item.width / 2, 0).x; }
}
