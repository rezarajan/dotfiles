pragma Singleton
// The focused window's global menu. Quickshell cannot open a DBusMenu by
// address, so scripts/appmenu.py speaks com.canonical.dbusmenu for us.
import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root

    property var titles: []          // top level
    property var stack: []           // open columns: [{parent, items}]
    property int rootId: -1          // title whose menu is open

    readonly property string service: Desktop.active?.menuService ?? ""
    readonly property string path: Desktop.active?.menuPath ?? ""

    function send(o) { helper.write(JSON.stringify(o) + "\n"); }
    function target() {
        titles = [];
        stack = [];
        send({ op: "target", service: service, path: path });
    }
    function openTitle(id) {
        rootId = id;
        stack = [];
        send({ op: "layout", id: id, depth: 0 });
    }
    function openSub(id, depth) {
        stack = stack.slice(0, depth);
        send({ op: "layout", id: id, depth: depth });
    }
    function trigger(id) {
        send({ op: "click", id: id });
        Panel.close();
    }

    onServiceChanged: Qt.callLater(target)
    onPathChanged: Qt.callLater(target)

    Process {
        id: helper
        command: [Quickshell.env("ACRYLIC_PYTHON") || "/usr/bin/python3", Quickshell.shellPath("scripts/appmenu.py")]
        running: true
        stdinEnabled: true
        onStarted: Qt.callLater(root.target)
        stdout: SplitParser {
            onRead: line => {
                const m = JSON.parse(line);
                if (m.id === 0) root.titles = m.items.filter(i => i.label !== "");
                else if (m.id !== undefined) {
                    const s = root.stack.slice(0, m.depth);
                    s.push({ parent: m.id, items: m.items });
                    root.stack = s;
                }
            }
        }
    }
}
