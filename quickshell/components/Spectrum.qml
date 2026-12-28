// Cava levels as rounded bars; `count` folds the 48 bands down.
import QtQuick
import qs
import qs.services

Row {
    id: spectrum
    property int count: 48
    property real barWidth: 3
    property color color: Theme.accent
    spacing: 2

    Repeater {
        model: spectrum.count
        Rectangle {
            required property int index
            readonly property real level: {
                const span = Cava.bars / spectrum.count;
                let peak = 0;
                for (let i = Math.floor(index * span); i < Math.floor((index + 1) * span); i++)
                    peak = Math.max(peak, Cava.levels[i] ?? 0);
                return Math.min(1, peak);
            }
            width: spectrum.barWidth
            height: Math.max(width, level * spectrum.height)
            anchors.verticalCenter: parent.verticalCenter
            radius: width / 2
            color: spectrum.color
            antialiasing: true
            Behavior on height { enabled: !Media.playing; Move {} }
        }
    }
}
