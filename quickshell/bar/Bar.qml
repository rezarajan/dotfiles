// Three floating islands: desktops/window/menu, clock, media/tray/status.
import Quickshell
import Quickshell.Wayland
import QtQuick
import qs

PanelWindow {
    id: barWindow
    anchors { top: true; left: true; right: true }
    implicitHeight: Theme.barHeight + Theme.gap
    exclusiveZone: implicitHeight
    color: "transparent"
    WlrLayershell.namespace: "acrylic-bar"

    BackgroundEffect.blurRegion: Region {
        Region { item: left; radius: Theme.barHeight / 2 }
        Region { item: clock; radius: Theme.barHeight / 2 }
        Region { item: right; radius: Theme.barHeight / 2 }
    }

    Workspaces { id: left; x: Theme.gap + 2; y: Theme.gap; bar: barWindow; maxWidth: clock.x - x - 12 }
    Clock { id: clock; y: Theme.gap; anchors.horizontalCenter: parent.horizontalCenter; bar: barWindow }
    Status { id: right; y: Theme.gap; anchors.right: parent.right; anchors.rightMargin: Theme.gap + 2; bar: barWindow }

    Tooltip { id: tooltip; bar: barWindow }
    function hint(item, text) { tooltip.show(item, text); }
    // centre of an item, in screen coordinates
    function centre(item) { return item.mapToItem(null, item.width / 2, 0).x; }
}
