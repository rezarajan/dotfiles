// The floating island of desktops, window and menu. The middle is popups/Hub.qml
// and the right popups/StatusDock.qml, windows of their own so they can grow out
// of the bar.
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
    }

    Workspaces { id: left; x: Theme.gap + 2; y: Theme.gap; bar: barWindow; maxWidth: (barWindow.width - Panel.hubWidth) / 2 - x - 12 }

    Tooltip { id: tooltip; bar: barWindow }
    function hint(item, text) { tooltip.show(item, text); }
    // centre of an item, in screen coordinates
    function centre(item) { return item.mapToItem(null, item.width / 2, 0).x; }
}
