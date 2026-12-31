// The solid part of a flared corner: a box minus a quarter ellipse, filled
// towards the top right (mirrored: the top left). Cuts a Shadow to match.
import QtQuick
import QtQuick.Shapes

Shape {
    id: root
    property bool mirrored: false
    preferredRendererType: Shape.CurveRenderer
    transform: Scale { origin.x: root.width / 2; xScale: root.mirrored ? -1 : 1 }
    ShapePath {
        strokeColor: "transparent"
        fillColor: "black"
        PathSvg {
            readonly property real w: root.width
            readonly property real h: root.height
            readonly property real k: 0.5523
            path: `M 0 0 L ${w} 0 L ${w} ${h} C ${w} ${h * (1 - k)} ${w * k} 0 0 0 Z`
        }
    }
}
