// Hover detail, under the hovered chip.
import Quickshell
import Quickshell.Wayland
import QtQuick
import qs
import qs.components
import qs.services

PopupWindow {
    id: tip
    required property var bar
    property var item: null
    property string text: ""

    function show(target, value) {
        if (!value) {
            if (item === target) { delay.stop(); item = null; }
            return;
        }
        item = target;
        text = value;
        delay.restart();
    }

    Timer { id: delay; interval: 450 }
    readonly property bool wanted: item !== null && !delay.running && Panel.popup === ""
    property real reveal: wanted ? 1 : 0
    Behavior on reveal { Move {} }
    visible: reveal > 0.01
    anchor.window: bar
    anchor.rect.x: item ? bar.centre(item) - implicitWidth / 2 : 0
    anchor.rect.y: bar.tipY ?? bar.implicitHeight + 4
    readonly property int side: 24                  // room for the shadow
    implicitWidth: label.implicitWidth + 24 + 2 * side
    implicitHeight: label.implicitHeight + 14 + side
    mask: Region {}                                 // the margin must not take clicks
    color: "transparent"
    BackgroundEffect.blurRegion: Region { item: card; radius: Theme.radius }

    Shadow { x: card.x; width: card.width; height: card.height; visible: card.height > 1 }

    Rectangle {
        id: card
        x: tip.side
        width: parent.width - 2 * tip.side
        height: Math.round((label.implicitHeight + 14) * tip.reveal)
        clip: true
        radius: Theme.radius
        color: Theme.popup
        border.width: 1
        border.color: Theme.hairline
        Label { id: label; x: 12; y: 7; opacity: tip.reveal; text: tip.text; elide: Text.ElideNone }
    }
}
