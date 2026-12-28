pragma Singleton
// CPU and memory, sampled from /proc.
import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root
    property real mem: 0
    property real memUsed: 0         // GiB
    property real memTotal: 0
    property real cpu: 0
    property var memHistory: new Array(40).fill(0)
    property var cpuHistory: new Array(40).fill(0)
    property var last: null

    FileView {
        id: meminfo
        path: "/proc/meminfo"
        onLoaded: {
            const kb = k => Number(text().match(new RegExp("^" + k + ":\\s+(\\d+)", "m"))[1]);
            const total = kb("MemTotal"), used = total - kb("MemAvailable");
            root.mem = used / total;
            root.memUsed = used / 1048576;
            root.memTotal = total / 1048576;
            root.memHistory = [...root.memHistory.slice(1), root.mem];
        }
    }
    FileView {
        id: stat
        path: "/proc/stat"
        onLoaded: {
            const f = text().split("\n")[0].trim().split(/\s+/).slice(1, 9).map(Number);
            const total = f.reduce((a, b) => a + b, 0), idle = f[3] + f[4];
            if (root.last) {
                const dt = total - root.last.total;
                root.cpu = dt > 0 ? 1 - (idle - root.last.idle) / dt : 0;
                root.cpuHistory = [...root.cpuHistory.slice(1), root.cpu];
            }
            root.last = { total: total, idle: idle };
        }
    }
    Timer {
        interval: 1500; running: true; repeat: true
        onTriggered: { meminfo.reload(); stat.reload(); }
    }
}
