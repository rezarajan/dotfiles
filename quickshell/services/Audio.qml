pragma Singleton
import Quickshell
import Quickshell.Services.Pipewire
import QtQuick

Singleton {
    id: root
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource
    readonly property var sinks: Pipewire.nodes.values.filter(n => n.isSink && !n.isStream && n.audio)
    readonly property real volume: sink?.audio?.volume ?? 0
    readonly property bool muted: sink?.audio?.muted ?? false
    readonly property string icon: muted || volume === 0 ? "󰖁" : volume < 0.34 ? "󰕿" : volume < 0.67 ? "󰖀" : "󰕾"

    function set(node, v) {
        if (!node?.audio) return;
        node.audio.volume = Math.max(0, Math.min(1, v));
        node.audio.muted = false;
    }
    function toggleMute(node) {
        if (node?.audio) node.audio.muted = !node.audio.muted;
    }

    PwObjectTracker { objects: [root.sink, root.source, ...root.sinks] }
}
