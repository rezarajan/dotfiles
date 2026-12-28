import Quickshell
import QtQuick
import qs
import qs.components
import qs.services

Pill {
    id: root
    required property var bar

    SystemClock { id: now; precision: SystemClock.Seconds }

    Chip {
        id: chip
        padding: 14
        active: Panel.popup === "calendar"
        Label {
            height: parent.height
            text: Qt.formatDateTime(now.date, "HH:mm:ss")
            font.weight: Font.DemiBold
            font.features: ({ "tnum": 1 })
        }
        onClicked: Panel.toggle("calendar", root.bar.screen, root.bar.centre(chip))
        onHoveredChanged: root.bar.hint(chip, hovered ? Qt.formatDateTime(now.date, "dddd, d MMMM yyyy") : "")
    }
}
