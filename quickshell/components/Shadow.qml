// A soft drop shadow around a pane, given the pane's geometry and put behind it.
// The part underneath is cut out: the panes are translucent and would darken.
import QtQuick
import QtQuick.Effects
import qs

Item {
    id: root
    property real radius: Theme.radius
    readonly property int reach: 32         // room for the blur and offset

    Item {
        id: soft
        anchors.fill: parent
        anchors.margins: -root.reach
        visible: false
        layer.enabled: true
        RectangularShadow {
            x: root.reach; y: root.reach; width: root.width; height: root.height
            radius: root.radius; offset.y: 6; blur: 28
            color: Theme.shadow
        }
    }
    Item {
        id: hole
        anchors.fill: soft
        visible: false
        layer.enabled: true
        Rectangle { x: root.reach; y: root.reach; width: root.width; height: root.height; radius: root.radius }
    }
    MultiEffect {
        anchors.fill: soft
        source: soft
        maskEnabled: true
        maskSource: hole
        maskInverted: true
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1
    }
}
