import QtQuick
import qs

Text {
    color: Theme.fg
    font.family: Theme.iconFont
    font.pixelSize: 16
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
    Behavior on color { Fade {} }
    onTextChanged: if (visible) pop.restart()
    SequentialAnimation on scale {
        id: pop
        running: false
        NumberAnimation { to: 0.65; duration: 70 }
        NumberAnimation { to: 1; duration: Theme.move; easing.type: Easing.OutBack }
    }
}
