pragma Singleton
// Keeping the machine awake, and who else is.
import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root
    property bool awake: false
    property var blockers: []       // [{ app, reason }], other programs'

    // held for as long as the process lives; setpriv takes the sleep down with it
    Process {
        running: root.awake
        command: ["kde-inhibit", "--power", "--screenSaver", "setpriv", "--pdeathsig", "TERM", "sleep", "infinity"]
        onExited: root.awake = false
    }

    function refresh() { list.running = true; }
    Process {
        id: list
        command: ["busctl", "--user", "--json=short", "get-property", "org.kde.Solid.PowerManagement",
            "/org/kde/Solid/PowerManagement/PolicyAgent", "org.kde.Solid.PowerManagement.PolicyAgent", "ActiveInhibitions"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (text) root.blockers = JSON.parse(text).data
                    // [what, who, why, ...]; ours is the one running setpriv
                    .filter(i => i[2] !== "setpriv")
                    .map(i => ({ app: i[1], reason: i[2] }));
            }
        }
    }
}
