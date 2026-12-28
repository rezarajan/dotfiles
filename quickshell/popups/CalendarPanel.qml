import Quickshell
import QtQuick
import qs
import qs.components
import qs.services

Item {
    id: root
    implicitWidth: 320
    implicitHeight: column.implicitHeight + 32

    SystemClock { id: clock; precision: SystemClock.Minutes }
    property int offset: 0
    // the day clicked, until the panel closes; today otherwise
    property var picked: null
    readonly property date selected: picked ?? clock.date
    Connections { target: Panel; function onPopupChanged() { if (Panel.popup !== "calendar") root.picked = null; } }
    function pick(day) {
        picked = day;
        const step = (day.getFullYear() - month.getFullYear()) * 12 + day.getMonth() - month.getMonth();
        if (step) go(step);
    }
    readonly property date month: new Date(clock.date.getFullYear(), clock.date.getMonth() + offset, 1)
    readonly property var days: {
        const first = new Date(month);
        first.setDate(1 - (month.getDay() + 6) % 7);       // Monday first
        return Array.from({ length: 42 }, (_, i) => new Date(first.getFullYear(), first.getMonth(), first.getDate() + i));
    }
    function go(step) {
        offset += step;
        slide.from = step * 24;
        slide.restart();
    }

    Column {
        id: column
        x: 16; y: 16
        width: parent.width - 32
        spacing: 10

        Item {
            width: parent.width; height: 32
            Swap { x: 4; height: parent.height; width: 180; text: Qt.formatDate(root.month, "MMMM yyyy") }
            Row {
                anchors.right: parent.right
                IconButton { size: 32; tip: "Previous month"; icon: "󰅁"; onClicked: root.go(-1) }
                IconButton { size: 32; tip: "Today"; icon: "󰃭"; onClicked: { root.picked = null; root.go(-root.offset); } }
                IconButton { size: 32; tip: "Next month"; icon: "󰅂"; onClicked: root.go(1) }
            }
        }

        Grid {
            columns: 7
            Repeater {
                model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]
                Label {
                    required property string modelData
                    width: column.width / 7; height: 24
                    horizontalAlignment: Text.AlignHCenter
                    text: modelData; color: Theme.fgDim; font.pixelSize: 11
                }
            }
        }
        Item {
            width: parent.width
            height: grid.implicitHeight
            clip: true
            Grid {
                id: grid
                columns: 7
                Repeater {
                    model: root.days
                    Item {
                        required property var modelData
                        readonly property bool today: modelData.toDateString() === clock.date.toDateString()
                        width: column.width / 7; height: 32
                        Rectangle {
                            anchors.centerIn: parent
                            width: 28; height: 28; radius: 14
                            color: parent.today ? Theme.accent : day.containsMouse ? Theme.tileHover : "transparent"
                            border.width: parent.modelData.toDateString() === root.selected.toDateString() ? 2 : 0
                            border.color: parent.today ? Theme.fg : Theme.accent
                            scale: day.pressed ? 0.88 : 1
                            Behavior on color { Fade {} }
                            Behavior on scale { NumberAnimation { duration: Theme.quick } }
                        }
                        Label {
                            anchors.centerIn: parent
                            text: modelData.getDate()
                            color: parent.today ? Theme.onAccent
                                : modelData.getMonth() === root.month.getMonth() ? Theme.fg : Qt.alpha(Theme.fgDim, 0.5)
                        }
                        MouseArea {
                            id: day
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: root.pick(parent.modelData)
                        }
                    }
                }
            }
            Move { id: slide; target: grid; property: "x"; to: 0 }
        }
    }
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.NoButton
        onWheel: w => root.go(w.angleDelta.y > 0 ? -1 : 1)
    }
}
