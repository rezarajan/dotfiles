// Anything that travels or resizes: fast start, long soft landing.
import QtQuick
import qs

NumberAnimation {
    duration: Theme.move
    easing.type: Easing.BezierSpline
    easing.bezierCurve: Theme.curve
}
