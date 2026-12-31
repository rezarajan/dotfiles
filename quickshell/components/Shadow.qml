// A soft drop shadow around a pane, given the pane's geometry and put behind it.
// The part underneath is cut out: the panes are translucent and would darken.
// A pane that reaches past its rectangle passes the rest as `cut`: the shadow
// is then blurred from the whole shape, so that it bends with its edges.
import QtQuick
import QtQuick.Effects
import qs

Item {
    id: root
    property real radius: Theme.radius
    readonly property int reach: 32         // room for the blur and offset
    property alias cut: extra.data          // more of the pane, in its coordinates
    readonly property bool flared: extra.children.length > 0

    Item {
        id: soft
        anchors.fill: parent
        anchors.margins: -root.reach
        visible: false
        layer.enabled: true
        MultiEffect {
            visible: root.flared
            y: 6; width: parent.width; height: parent.height
            source: hole
            autoPaddingEnabled: false
            blurEnabled: true; blur: 1; blurMax: 28
            opacity: Theme.shadow.a * 0.85     // to match the plain one
        }
        RectangularShadow {
            visible: !root.flared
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
        Rectangle { x: root.reach; y: root.reach; width: root.width; height: root.height; radius: root.radius; color: "black" }
        Item { id: extra; x: root.reach; y: root.reach }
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
