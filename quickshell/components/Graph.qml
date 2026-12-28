// Sparkline for a 0..1 history.
import QtQuick
import qs

Canvas {
    id: graph
    property var values: []
    property color stroke: Theme.accent
    onValuesChanged: requestPaint()
    onStrokeChanged: requestPaint()
    onPaint: {
        const c = getContext("2d");
        c.reset();
        if (values.length < 2) return;
        const x = i => i * width / (values.length - 1);
        const y = v => height - 1 - v * (height - 2);
        c.beginPath();
        c.moveTo(0, y(values[0]));
        values.forEach((v, i) => c.lineTo(x(i), y(v)));
        c.lineWidth = 1.5;
        c.strokeStyle = stroke;
        c.stroke();
        c.lineTo(width, height);
        c.lineTo(0, height);
        c.fillStyle = Qt.alpha(stroke, 0.16);
        c.fill();
    }
}
