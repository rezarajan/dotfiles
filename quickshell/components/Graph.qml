// Sparkline for a 0..1 history. A vector shape, not a Canvas: that one is
// cleared and re-uploaded on every sample, which flickers.
import QtQuick
import QtQuick.Shapes
import qs

Item {
    id: graph
    property var values: []
    property color stroke: Theme.accent
    clip: true

    // each new sample scrolls in from the right, one step
    property real slide: 1
    onValuesChanged: scroll.restart()
    NumberAnimation { id: scroll; target: graph; property: "slide"; from: 0; to: 1; duration: Theme.move; easing.type: Easing.OutCubic }

    readonly property var points: {
        const n = values.length;
        if (n < 3) return [Qt.point(0, height), Qt.point(width, height)];
        const step = width / (n - 2);
        return values.map((v, i) => Qt.point((i - slide) * step, height - 1 - v * (height - 2)));
    }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: -1
            fillColor: Qt.alpha(graph.stroke, 0.16)
            PathPolyline {
                path: [Qt.point(-graph.width, graph.height), ...graph.points,
                    Qt.point(graph.points[graph.points.length - 1].x, graph.height)]
            }
        }
        ShapePath {
            strokeWidth: 1.5
            strokeColor: graph.stroke
            fillColor: "transparent"
            joinStyle: ShapePath.RoundJoin
            PathPolyline { path: graph.points }
        }
    }
}
