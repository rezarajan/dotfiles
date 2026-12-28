// One floating island of the bar.
import QtQuick
import qs

Rectangle {
    default property alias content: row.data
    property alias spacing: row.spacing
    property int padding: 4
    property bool bare: false        // contents only, on a surface drawn elsewhere
    implicitWidth: row.implicitWidth + padding * 2
    implicitHeight: Theme.barHeight
    radius: height / 2
    color: bare ? "transparent" : Theme.panel
    border.width: 1
    border.color: bare ? "transparent" : Theme.hairline
    Behavior on color { Fade {} }
    visible: row.implicitWidth > 0
    Behavior on implicitWidth {
        NumberAnimation { duration: Theme.move; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curve }
    }
    Row {
        id: row
        anchors.verticalCenter: parent.verticalCenter
        x: parent.padding
        height: parent.height - 6
        spacing: 2
    }
}
