// The hub's calendar tab: the chosen day, large, beside the month.
import Quickshell
import QtQuick
import qs
import qs.components

Item {
    implicitHeight: month.implicitHeight
    SystemClock { id: now; precision: SystemClock.Minutes }
    Rectangle {
        x: 20; y: 16
        width: parent.width - month.width - 40; height: parent.height - 32
        radius: Theme.radius
        color: Theme.tile
        Column {
            anchors.centerIn: parent
            spacing: 0
            readonly property int away: Math.round((new Date(month.selected.getFullYear(), month.selected.getMonth(), month.selected.getDate())
                - new Date(now.date.getFullYear(), now.date.getMonth(), now.date.getDate())) / 86400000)
            Label { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDate(month.selected, "dddd"); color: Theme.accent; font.pixelSize: 17; font.weight: Font.DemiBold }
            Label { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDate(month.selected, "d"); font.pixelSize: 88; font.weight: Font.Bold }
            Label { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDate(month.selected, "MMMM yyyy"); color: Theme.fgDim; font.pixelSize: 14 }
            Label {
                anchors.horizontalCenter: parent.horizontalCenter
                text: parent.away === 0 ? "Today" : parent.away === 1 ? "Tomorrow" : parent.away === -1 ? "Yesterday"
                    : parent.away > 0 ? "In " + parent.away + " days" : -parent.away + " days ago"
                color: Theme.fgDim; font.pixelSize: 12
            }
        }
    }
    CalendarPanel { id: month; anchors.right: parent.right; anchors.rightMargin: 4; width: 340; height: implicitHeight }
}
