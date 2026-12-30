pragma Singleton
// Screens: brightness, night light and modes. Brightness comes from KDE's
// ScreenBrightness service (laptop panels, and monitors KWin drives itself),
// else from ddcutil over DDC/CI, which KWin does not do for every monitor.
import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root

    property var outputs: []        // kscreen-doctor's, enabled ones only
    property var levels: []         // [{ id, connector, label, value (0..1), max, ddc }]
    property bool nightLight: false

    function refresh() {
        screens.running = true;
        night.running = true;
        readLevels();
    }
    Component.onCompleted: refresh()

    // replace a list only when it differs: a new one rebuilds the panel
    function differs(a, b) { return JSON.stringify(a) !== JSON.stringify(b); }
    // asking DDC which monitors exist is slow, so only when the screens change
    readonly property string connected: outputs.map(o => o.name).join()
    property string detectedFor: "?"     // the screens the last reading was for
    property string readingFor: ""
    function readLevels() { if (!writer.running) brightness.running = true; }
    onConnectedChanged: readLevels()
    // plugging a screen in or out; DDC needs a moment to answer afterwards
    Connections { target: Quickshell; function onScreensChanged() { hotplug.restart(); } }
    Timer { id: hotplug; interval: 2000; onTriggered: screens.running = true }

    Process {
        id: screens
        command: ["kscreen-doctor", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (!text) return;
                const found = JSON.parse(text).outputs.filter(o => o.enabled);
                if (root.differs(found, root.outputs)) root.outputs = found;
            }
        }
    }
    // kscreen-doctor's settings, e.g. configure("DP-2", "scale.1.25")
    function configure(output, setting) { apply(["output." + output + "." + setting]); }
    // show a new mode or scale at once, then read back what KWin accepted
    property var queued: []
    function apply(settings) {
        outputs = outputs.map(o => {
            const next = Object.assign({}, o);
            for (const setting of settings) {
                const [, name, key, ...value] = setting.split(".");
                if (name !== o.name) continue;
                if (key === "mode") next.currentModeId = value.join(".");
                if (key === "scale") next.scale = Number(value.join("."));
            }
            return next;
        });
        queued = queued.concat(settings);
        send();
    }
    function send() {
        if (setter.running || !queued.length) return;
        setter.command = ["kscreen-doctor"].concat(queued);
        queued = [];
        setter.running = true;
    }
    Process {
        id: setter
        onExited: {
            if (root.queued.length) root.send();
            else screens.running = true;
        }
    }
    // a new scale changes a screen's logical size: move the screens right of and
    // below it by the difference, in the same command, so none overlap or gap
    function setScale(name, scale) {
        const o = outputs.find(x => x.name === name);
        const mode = o?.modes.find(m => m.id === o.currentModeId);
        if (!mode) return;
        const turned = o.rotation === 2 || o.rotation === 8;
        const w = turned ? mode.size.height : mode.size.width, h = turned ? mode.size.width : mode.size.height;
        const dw = Math.round(w / scale) - Math.round(w / o.scale), dh = Math.round(h / scale) - Math.round(h / o.scale);
        const args = ["output." + name + ".scale." + scale];
        for (const n of outputs) {
            const x = n.pos.x >= o.pos.x + Math.round(w / o.scale) ? n.pos.x + dw : n.pos.x;
            const y = n.pos.y >= o.pos.y + Math.round(h / o.scale) ? n.pos.y + dh : n.pos.y;
            if (x !== n.pos.x || y !== n.pos.y) args.push("output." + n.name + ".position." + x + "," + y);
        }
        apply(args);
    }
    // every screen, or only the named one when it is known
    function nudge(step, connector) {
        const own = levels.filter(l => l.connector === connector);
        for (const l of own.length ? own : levels) setLevel(l.id, l.value + step);
    }
    function screenOff() { off.start(); }
    // after the click has been released, or that wakes the screen again
    Timer { id: off; interval: 700; onTriggered: Quickshell.execDetached(["kscreen-doctor", "--dpms", "off"]) }

    // one line per screen: kind|id|connector|label|value|max
    Process {
        id: brightness
        // known DDC monitors are passed in as arguments, to skip detection
        command: ["sh", "-c", `
            svc=org.kde.ScreenBrightness path=/org/kde/ScreenBrightness found=
            get() { busctl --user get-property $svc $path/$1 $svc.Display $2 | cut -d' ' -f2- | tr -d '"'; }
            for d in $(busctl --user get-property $svc $path $svc DisplaysDBusNames | cut -d' ' -f3- | tr -d '"'); do
                echo "kde|$d||$(get $d Label)|$(get $d Brightness)|$(get $d MaxBrightness)"; found=1
            done
            [ -n "$found" ] && exit
            if [ $# -gt 0 ]; then printf '%s\\n' "$@"; else ddcutil detect --brief 2>/dev/null | awk '
                /^Display/ { on = 1 } /^Invalid/ { on = 0 }
                on && /I2C bus:/ { sub(".*-", ""); bus = $0 }
                on && /DRM connector:/ { con = $3; sub("^card[0-9]+-", "", con) }
                on && /Monitor:/ { split($2, m, ":"); print bus "|" con "|" m[2] }'; fi |
            while IFS='|' read -r bus con label; do
                set -- $(ddcutil --bus "$bus" --brief getvcp 10 2>/dev/null)
                [ "$3" = C ] && echo "ddc|$bus|$con|$label|$4|$5"
            done`, "sh"].concat(root.detectedFor !== root.connected ? [] : root.levels.filter(l => l.ddc).map(l => [l.id, l.connector, l.label].join("|")))
        onStarted: root.readingFor = root.connected
        // the screens changed while this was reading
        onExited: if (root.readingFor !== root.connected) Qt.callLater(root.readLevels)
        stdout: StdioCollector {
            onStreamFinished: {
                const found = text.split("\n").filter(l => l).map(l => {
                    const [kind, id, connector, label, value, max] = l.split("|");
                    return { ddc: kind === "ddc", id: id, connector: connector, label: label, value: value / max, max: Number(max) };
                });
                root.detectedFor = found.some(l => l.ddc) ? root.readingFor : "?";
                if (root.differs(found, root.levels)) root.levels = found;
            }
        }
    }

    // DDC writes take a while: one at a time, always ending on the latest value
    property var pending: ({})
    function setLevel(id, value) {
        const v = Math.max(0.01, Math.min(1, value));
        const level = levels.find(l => l.id === id);
        if (!level) return;
        levels = levels.map(l => l.id === id ? Object.assign({}, l, { value: v }) : l);
        pending[id] = level;
        pending[id].value = v;
        flush();
    }
    function flush() {
        const id = Object.keys(pending)[0];
        if (writer.running || id === undefined) return;
        const l = pending[id], raw = String(Math.round(l.value * l.max));
        delete pending[id];
        writer.command = l.ddc ? ["ddcutil", "--bus", l.id, "setvcp", "10", raw]
            : ["busctl", "--user", "call", "org.kde.ScreenBrightness", "/org/kde/ScreenBrightness/" + l.id,
               "org.kde.ScreenBrightness.Display", "SetBrightness", "iu", raw, "0"];
        writer.running = true;
    }
    Process { id: writer; onExited: root.flush() }

    // KWin's own shortcut, so the state stays KWin's
    function toggleNight() {
        Quickshell.execDetached(["busctl", "--user", "call", "org.kde.kglobalaccel",
            "/component/kwin", "org.kde.kglobalaccel.Component", "invokeShortcut", "s", "Toggle Night Color"]);
        probe.restart();
    }
    Timer { id: probe; interval: 400; onTriggered: night.running = true }
    Process {
        id: night
        command: ["busctl", "--user", "get-property", "org.kde.KWin", "/org/kde/KWin/NightLight",
            "org.kde.KWin.NightLight", "inhibited", "enabled"]
        stdout: StdioCollector {
            onStreamFinished: root.nightLight = text.trim() === "b false\nb true"
        }
    }
}
