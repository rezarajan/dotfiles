pragma Singleton
// The menu panel's content: the focused window's global menu, or a tray icon's.
// Quickshell cannot open a DBusMenu by address, so scripts/appmenu.py speaks
// com.canonical.dbusmenu for the former; tray menus come as QsMenu handles.
// Both are drawn by popups/MenuPanel.qml, never as native Qt menus, so every
// dropdown has the same acrylic.
import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root

    property var titles: []          // top level
    property var appStack: []        // open columns of the window's menu
    property var trayChain: []       // open handles of a tray menu, root first
    readonly property var stack: trayChain.length ? trayStack : appStack   // [{parent, items}]
    property int rootId: -1          // title whose menu is open

    readonly property string service: Desktop.active?.menuService ?? ""
    readonly property string path: Desktop.active?.menuPath ?? ""

    function send(o) { helper.write(JSON.stringify(o) + "\n"); }
    function target() {
        titles = [];
        appStack = [];
        send({ op: "target", service: service, path: path });
    }
    function openTitle(id) {
        rootId = id;
        trayChain = [];
        appStack = [];
        send({ op: "layout", id: id, depth: 0 });
    }
    function openTray(handle) {
        rootId = -1;
        trayChain = [handle];
    }
    function closeFrom(depth) {
        if (trayChain.length > depth) trayChain = trayChain.slice(0, depth);
        else if (!trayChain.length && appStack.length > depth) appStack = appStack.slice(0, depth);
    }
    function openSub(id, depth) {
        if (trayChain.length) { trayChain = [...trayChain.slice(0, depth), id]; return; }
        appStack = appStack.slice(0, depth);
        send({ op: "layout", id: id, depth: depth });
    }
    function trigger(id) {
        if (trayChain.length) id.triggered();
        else send({ op: "click", id: id });
        Panel.close();
    }

    // one opener per column; three levels of submenu are plenty for a tray
    QsMenuOpener { id: tray0; menu: root.trayChain[0] ?? null }
    QsMenuOpener { id: tray1; menu: root.trayChain[1] ?? null }
    QsMenuOpener { id: tray2; menu: root.trayChain[2] ?? null }
    QsMenuOpener { id: tray3; menu: root.trayChain[3] ?? null }
    readonly property var trayStack: [tray0, tray1, tray2, tray3].slice(0, trayChain.length).map((o, i) => ({
        parent: trayChain[i],
        items: (o.children?.values ?? []).map(e => ({
            id: e, label: e.text, enabled: e.enabled, separator: e.isSeparator,
            checked: e.checkState === Qt.Checked, submenu: e.hasChildren
        }))
    }))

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
                    const s = root.appStack.slice(0, m.depth);
                    s.push({ parent: m.id, items: m.items });
                    root.appStack = s;
                }
            }
        }
    }
}
