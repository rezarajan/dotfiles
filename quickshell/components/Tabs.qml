// The tab row of the drop-downs: icon over label, with an underline that slides
// to the current one. Clicking or scrolling picks a tab.
import QtQuick
import qs
import qs.services

Item {
    id: root
    required property var tabs      // [{ name, label, icon }], name being the popup's
    required property int page
    property bool settled: true     // false while opening: land on the tab directly

    implicitHeight: 52
    readonly property real cell: width / tabs.length
    function step(by) { Panel.popup = tabs[Math.max(0, Math.min(tabs.length - 1, page + by))].name; }

    Repeater {
        model: root.tabs
        Item {
            id: tab
            required property var modelData
            required property int index
            readonly property bool current: root.page === index
            x: index * root.cell
            width: root.cell; height: root.height
            Rectangle {
                anchors.centerIn: parent
                width: Math.min(110, parent.width - 8); height: 44; radius: Theme.radius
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
                onWheel: w => root.step(w.angleDelta.y > 0 ? -1 : 1)
            }
        }
    }
    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Theme.hairline }
    Rectangle {
        anchors.bottom: parent.bottom
        x: root.page * root.cell + (root.cell - width) / 2
        width: 64; height: 3; topLeftRadius: 3; topRightRadius: 3
        color: Theme.accent
        Behavior on x { enabled: root.settled; Move {} }
    }
}
