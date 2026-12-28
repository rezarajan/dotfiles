// The hub's calendar tab: today, large, beside the month.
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
            Label { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDate(now.date, "dddd"); color: Theme.accent; font.pixelSize: 17; font.weight: Font.DemiBold }
            Label { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDate(now.date, "d"); font.pixelSize: 88; font.weight: Font.Bold }
            Label { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDate(now.date, "MMMM yyyy"); color: Theme.fgDim; font.pixelSize: 14 }
        }
    }
    CalendarPanel { id: month; anchors.right: parent.right; anchors.rightMargin: 4; width: 340; height: implicitHeight }
}
