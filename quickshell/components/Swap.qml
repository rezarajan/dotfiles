// A label that slides the old text out and the new one in when it changes.
import QtQuick
import qs

Item {
    id: swap
    property string text: ""
    property alias color: label.color
    property alias font: label.font
    property alias horizontalAlignment: label.horizontalAlignment
    property real maxWidth: 10000
    property string shown: ""

    implicitWidth: Math.min(label.implicitWidth, maxWidth)
    implicitHeight: label.implicitHeight
    clip: true
    Component.onCompleted: shown = text
    onTextChanged: change.restart()

    SequentialAnimation {
        id: change
        ParallelAnimation {
            NumberAnimation { target: label; property: "opacity"; to: 0; duration: Theme.quick }
            NumberAnimation { target: label; property: "y"; to: -6; duration: Theme.quick }
        }
        ScriptAction { script: { swap.shown = swap.text; label.y = 8; } }
        ParallelAnimation {
            NumberAnimation { target: label; property: "opacity"; to: 1; duration: Theme.move }
            Move { target: label; property: "y"; to: 0 }
        }
    }
    Label {
        id: label
        width: swap.width
        height: swap.height
        text: swap.shown
    }
}
