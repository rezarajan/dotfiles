import Quickshell
import QtQuick
import qs
import qs.components
import qs.services

Item {
    id: root
    implicitWidth: 400
    implicitHeight: 64 + Math.max(96, Math.min(list.contentHeight, 520)) + 8

    Label { x: 16; y: 16; height: 32; text: "Notifications"; font.pixelSize: 15; font.weight: Font.DemiBold }
    Row {
        anchors.right: parent.right
        anchors.rightMargin: 16
        y: 16
        spacing: 4
        IconButton { size: 32; tip: "Do not disturb"; icon: Notifs.dnd ? "󰂛" : "󰂚"; on: Notifs.dnd; onClicked: Notifs.dnd = !Notifs.dnd }
        IconButton { size: 32; tip: "Clear all"; icon: "󰩹"; enabled: Notifs.count > 0; onClicked: Notifs.clear() }
    }

    ListView {
        id: list
        x: 16; y: 60
        width: parent.width - 32
        height: root.implicitHeight - 72
        clip: true
        spacing: 8
        model: ScriptModel { values: Notifs.history }
        delegate: NotifCard {
            required property var modelData
            width: ListView.view.width
            note: modelData
            onDismissed: modelData.dismiss()
        }
        add: Transition {
            Move { property: "x"; from: list.width; to: 0 }
            NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.move }
        }
        remove: Transition {
            Move { property: "x"; to: list.width }
            NumberAnimation { property: "opacity"; to: 0; duration: Theme.move }
        }
        displaced: Transition { Move { properties: "x,y" } NumberAnimation { property: "opacity"; to: 1 } }
    }
    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 80
        spacing: 8
        opacity: Notifs.count === 0 ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.slow } }
        Glyph { anchors.horizontalCenter: parent.horizontalCenter; text: "󰂜"; font.pixelSize: 32; color: Theme.fgDim }
        Label { text: "All caught up"; color: Theme.fgDim }
    }
}
