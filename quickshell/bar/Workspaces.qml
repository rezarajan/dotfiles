// Desktops, the focused window and its global menu.
import QtQuick
import org.kde.kirigami as Kirigami
import qs
import qs.components
import qs.services

Row {
    id: root
    required property var bar
    property real maxWidth: 800
    spacing: Theme.gap
    height: Theme.barHeight


    Pill {
        id: island
        spacing: 2

        Item {
            id: desks
            width: deskRow.width
            height: parent.height
            readonly property int at: Math.max(0, Desktop.ids.indexOf(Desktop.current))
            readonly property var target: { deskRow.width; return repeater.itemAt(at); }

            // the two edges move at different speeds, so the pill stretches
            Rectangle {
                id: marker
                property real start: desks.at * 24 + 2
                property real end: desks.at * 24 + 34
                property bool forward: true
                x: start
                width: end - start
                anchors.verticalCenter: parent.verticalCenter
                height: 20; radius: 10
                color: Theme.accent
                Behavior on start { NumberAnimation { duration: marker.forward ? Theme.slow : Theme.quick * 1.5; easing.type: Easing.OutCubic } }
                Behavior on end { NumberAnimation { duration: marker.forward ? Theme.quick * 1.5 : Theme.slow; easing.type: Easing.OutCubic } }
            }
            onAtChanged: {
                marker.forward = at * 24 + 2 > marker.start;
                marker.start = Qt.binding(() => desks.at * 24 + 2);
                marker.end = Qt.binding(() => desks.at * 24 + 34);
            }

            Row {
                id: deskRow
                height: parent.height
                Repeater {
                    id: repeater
                    model: Desktop.ids
                    Item {
                        id: desk
                        required property var modelData
                        required property int index
                        readonly property bool current: Desktop.current === modelData
                        width: current ? 36 : 24
                        height: deskRow.height
                        Behavior on width { Move {} }
                        Rectangle {
                            anchors.centerIn: parent
                            width: parent.width - 4; height: 20; radius: 10
                            color: desk.current ? "transparent" : area.containsMouse ? Theme.tileHover
                                : Desktop.occupied[desk.modelData] ? Theme.tile : "transparent"
                            Behavior on color { Fade {} }
                        }
                        Label {
                            anchors.centerIn: parent
                            text: desk.index + 1
                            font.pixelSize: 12
                            font.weight: desk.current ? Font.DemiBold : Font.Normal
                            color: desk.current ? Theme.onAccent
                                : Desktop.occupied[desk.modelData] ? Theme.fg : Theme.fgDim
                        }
                        MouseArea {
                            id: area
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: Desktop.activate(desk.modelData)
                            onWheel: w => Desktop.cycle(w.angleDelta.y > 0 ? -1 : 1)
                            onContainsMouseChanged: root.bar.hint(desk, containsMouse ? Desktop.names[desk.index] : "")
                        }
                    }
                }
            }
        }

        Item {
            visible: Desktop.active !== null
            width: visible ? appRow.implicitWidth + 16 : 0
            clip: true
            Behavior on width { Move {} }
            height: parent.height
            Row {
                id: appRow
                x: 8
                height: parent.height
                spacing: 7
                Kirigami.Icon {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 18; height: 18
                    source: Desktop.active?.icon ?? ""
                }
                Swap {
                    height: parent.height
                    maxWidth: AppMenu.titles.length ? 180 : 420
                    width: implicitWidth
                    text: (AppMenu.titles.length ? Desktop.active?.appName : Desktop.active?.title) ?? ""
                    font.weight: Font.DemiBold
                }
            }
            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                onContainsMouseChanged: root.bar.hint(parent, containsMouse ? Desktop.active?.title ?? "" : "")
            }
        }

        // menu titles that fit; the rest stay reachable under "more"
        Repeater {
            model: AppMenu.titles
            Chip {
                id: title
                required property var modelData
                required property int index
                visible: index < Math.max(1, Math.floor((root.maxWidth - 340) / 66))
                padding: 9
                active: Panel.popup === "menu" && AppMenu.rootId === modelData.id
                Label { height: parent.height; text: title.modelData.label }
                function show() {
                    AppMenu.openTitle(modelData.id);
                    Panel.open("menu", root.bar.screen, title.mapToItem(null, 0, 0).x);
                }
                onClicked: (Panel.popup === "menu" && active) ? Panel.close() : show()
                // as in any menu bar: once one is open, hovering switches
                onEntered: if (Panel.popup === "menu" && !active) show()
            }
        }
    }
}
