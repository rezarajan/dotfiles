// One notification, as a toast or in the history.
import Quickshell
import Quickshell.Widgets
import QtQuick
import qs
import qs.services

Rectangle {
    id: card
    required property var note
    property bool toast: false
    signal dismissed()
    signal expandRequested()
    property bool deck: false        // part of a collapsed stack: a click opens it
    property real contentOpacity: 1

    implicitHeight: Math.max(body.implicitHeight, 40) + 24
    // toasts unroll in place; height, so the blur behind them follows
    property real reveal: 1
    height: implicitHeight * reveal
    clip: height < implicitHeight - 0.5
    radius: Theme.radius
    color: toast ? Theme.popup : area.containsMouse ? Theme.tileHover : Theme.tile
    border.width: 1
    border.color: note?.urgency === 2 ? Theme.negative : Theme.hairline
    Behavior on color { Fade {} }

    // apps send a path, a URL or a theme icon name
    function resolve(s) {
        if (!s) return "";
        if (s.startsWith("/")) return "file://" + s;
        if (s.includes(":")) return s;
        return Quickshell.iconPath(s, true);
    }
    readonly property string picture: resolve(note?.image) || resolve(note?.appIcon)

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: m => {
            if (card.deck && m.button === Qt.LeftButton) return card.expandRequested();
            const act = card.note.actions.find(a => a.identifier === "default");
            if (m.button === Qt.LeftButton && act) act.invoke();
            else card.dismissed();
        }
    }
    ClippingRectangle {
        x: 12; y: 12
        width: 40; height: 40; radius: 10
        color: Theme.tile
        opacity: card.contentOpacity
        Glyph { anchors.centerIn: parent; text: "󰂚"; visible: card.picture === ""; color: Theme.fgDim }
        Image {
            anchors.fill: parent
            source: card.picture
            sourceSize: Qt.size(80, 80)
            fillMode: Image.PreserveAspectFit
            asynchronous: true
        }
    }
    Column {
        id: body
        x: 62; y: 12
        width: card.width - x - 36
        spacing: 2
        opacity: card.contentOpacity
        Label { width: parent.width; text: card.note?.appName ?? ""; color: Theme.fgDim; font.pixelSize: 11 }
        Label { width: parent.width; text: card.note?.summary ?? ""; font.weight: Font.DemiBold }
        Label {
            width: parent.width
            visible: text !== ""
            text: card.note?.body ?? ""
            textFormat: Text.StyledText
            wrapMode: Text.WordWrap
            maximumLineCount: card.toast ? 3 : 6
            color: Theme.fg
            font.pixelSize: 12
        }
        Flow {
            width: parent.width
            spacing: 6
            topPadding: 4
            visible: actions.count > 0
            Repeater {
                id: actions
                model: (card.note?.actions ?? []).filter(a => a.identifier !== "default")
                Chip {
                    required property var modelData
                    height: 26
                    color: hovered ? Theme.tileHover : Theme.tile
                    Label { height: parent.height; text: modelData.text; font.pixelSize: 12 }
                    onClicked: modelData.invoke()
                }
            }
        }
    }
    IconButton {
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 6
        size: 24
        icon: "󰅖"
        tip: "Dismiss"
        opacity: !card.deck && (area.containsMouse || hovering.hovered) ? 1 : 0
        visible: opacity > 0
        onClicked: card.dismissed()
    }
    HoverHandler { id: hovering }
    readonly property bool hovered: hovering.hovered
}
