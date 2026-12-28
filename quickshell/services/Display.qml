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
        if (!writer.running) brightness.running = true;
    }
    Component.onCompleted: refresh()

    Process {
        id: screens
        command: ["kscreen-doctor", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (text) root.outputs = JSON.parse(text).outputs.filter(o => o.enabled);
            }
        }
    }
    // kscreen-doctor's settings, e.g. configure("DP-2", "scale.1.25")
    function configure(output, setting) {
        Quickshell.execDetached(["kscreen-doctor", "output." + output + "." + setting]);
        settle.restart();
    }
    function screenOff() { off.start(); }
    Timer { id: settle; interval: 1500; onTriggered: screens.running = true }
    // after the click has been released, or that wakes the screen again
    Timer { id: off; interval: 700; onTriggered: Quickshell.execDetached(["kscreen-doctor", "--dpms", "off"]) }

    // one line per screen: kind|id|connector|label|value|max
    Process {
        id: brightness
        command: ["sh", "-c", `
            svc=org.kde.ScreenBrightness path=/org/kde/ScreenBrightness found=
            get() { busctl --user get-property $svc $path/$1 $svc.Display $2 | cut -d' ' -f2- | tr -d '"'; }
            for d in $(busctl --user get-property $svc $path $svc DisplaysDBusNames | cut -d' ' -f3- | tr -d '"'); do
                echo "kde|$d||$(get $d Label)|$(get $d Brightness)|$(get $d MaxBrightness)"; found=1
            done
            [ -n "$found" ] && exit
            ddcutil detect --brief 2>/dev/null | awk '
                /^Display/ { on = 1 } /^Invalid/ { on = 0 }
                on && /I2C bus:/ { sub(".*-", ""); bus = $0 }
                on && /DRM connector:/ { con = $3; sub("^card[0-9]+-", "", con) }
                on && /Monitor:/ { split($2, m, ":"); print bus "|" con "|" m[2] }' |
            while IFS='|' read -r bus con label; do
                set -- $(ddcutil --bus "$bus" --brief getvcp 10 2>/dev/null)
                [ "$3" = C ] && echo "ddc|$bus|$con|$label|$4|$5"
            done`]
        stdout: StdioCollector {
            onStreamFinished: root.levels = text.split("\n").filter(l => l).map(l => {
                const [kind, id, connector, label, value, max] = l.split("|");
                return { ddc: kind === "ddc", id: id, connector: connector, label: label, value: value / max, max: Number(max) };
            })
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
        Quickshell.execDetached(["qdbus6", "org.kde.kglobalaccel", "/component/kwin",
            "org.kde.kglobalaccel.Component.invokeShortcut", "Toggle Night Color"]);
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
