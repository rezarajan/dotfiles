pragma Singleton
// The player the chip and the media panel act on: the one picked by hand,
// else the one that is playing.
import Quickshell
import Quickshell.Services.Mpris
import QtQuick

Singleton {
    id: root

    // plasma-browser-integration mirrors the browser's own player; keep one
    readonly property var players: {
        const all = Mpris.players.values.filter(p => !p.dbusName.endsWith("playerctld"));
        const integrated = all.filter(p => p.dbusName.includes("plasma-browser-integration"));
        return all.filter(p => integrated.includes(p)
            || !integrated.some(q => q.trackTitle === p.trackTitle));
    }
    property var chosen: null
    readonly property var player: (chosen && players.includes(chosen)) ? chosen
        : players.find(p => p.isPlaying) ?? players[0] ?? null
    readonly property bool playing: player?.isPlaying ?? false

    function time(s) {
        s = Math.max(0, Math.floor(s));
        const h = Math.floor(s / 3600), m = Math.floor(s / 60) % 60;
        const mm = h ? String(m).padStart(2, "0") : m;
        return (h ? h + ":" : "") + mm + ":" + String(s % 60).padStart(2, "0");
    }
}
