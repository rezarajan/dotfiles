pragma Singleton
// The player the chip and the media panel act on: the one picked by hand,
// else the one that is playing.
import Quickshell
import Quickshell.Services.Mpris
import QtQuick

Singleton {
    id: root

    // Stopped means nothing is loaded: Chromium stays on the bus like that after
    // the tab closes. Paused players stay.
    // Chromium is on the bus twice: its own player and plasma-browser-integration's,
    // which has the artwork. Keep that one. They share a process, not a title (the
    // native one can append the site name), so the title is only the fallback.
    readonly property var players: {
        const all = Mpris.players.values.filter(p => !p.dbusName.endsWith("playerctld")
            && p.playbackState !== MprisPlaybackState.Stopped);
        const integrated = all.filter(p => p.dbusName.includes("plasma-browser-integration"));
        const mirrors = (q, p) => p.dbusName.endsWith(".instance" + q.metadata["kde:pid"])
            || (q.trackTitle !== "" && p.trackTitle.startsWith(q.trackTitle));
        return all.filter(p => integrated.includes(p) || !integrated.some(q => mirrors(q, p)));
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
