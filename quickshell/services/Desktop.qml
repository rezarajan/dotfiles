pragma Singleton
// Virtual desktops and windows, from Plasma's own task manager library.
// KWin hands these to us only because quickshell.desktop authorises the
// binary (home-manager/desktop/quickshell.nix).
import Quickshell
import QtQml
import QtQml.Models
import org.kde.taskmanager as TM

Singleton {
    id: root

    readonly property var ids: info.desktopIds
    readonly property var names: info.desktopNames
    readonly property var current: info.currentDesktop
    property var active: null        // delegate object of the focused window
    property var occupied: ({})

    // TaskManager's requestActivate is not callable from QML: ask KWin
    function activate(id) {
        Quickshell.execDetached(["busctl", "--user", "set-property", "org.kde.KWin",
            "/VirtualDesktopManager", "org.kde.KWin.VirtualDesktopManager", "current", "s", id]);
    }
    function cycle(step) {
        const n = ids.length;
        if (n) activate(ids[(ids.indexOf(current) + step + n) % n]);
    }
    function refresh() {
        let found = null;
        const occ = {};
        for (let i = 0; i < windows.count; i++) {
            const w = windows.objectAt(i);
            if (!w) continue;
            if (w.isActive) found = w;
            for (const d of w.desktops) occ[d] = true;
        }
        occupied = occ;
        // A popup of ours taking focus must not blank the title and menu
        if (found || Panel.popup === "") active = found;
    }

    TM.VirtualDesktopInfo { id: info }
    TM.TasksModel {
        id: tasks
        groupMode: TM.TasksModel.GroupDisabled
        filterByVirtualDesktop: false
        filterByActivity: false
        filterByScreen: false
    }
    Instantiator {
        id: windows
        model: tasks
        delegate: QtObject {
            required property var model
            readonly property bool isActive: model.IsActive === true
            readonly property string title: model.display ?? ""
            // Stable while the title churns (spinners, progress)
            readonly property string name: model.AppName || model.AppId || ""
            readonly property var icon: model.decoration
            readonly property var desktops: model.VirtualDesktops ?? []
            readonly property string menuService: model.ApplicationMenuServiceName ?? ""
            readonly property string menuPath: model.ApplicationMenuObjectPath ?? ""
            onIsActiveChanged: Qt.callLater(root.refresh)
            onDesktopsChanged: Qt.callLater(root.refresh)
        }
        onObjectAdded: Qt.callLater(root.refresh)
        onObjectRemoved: (i, o) => {
            if (root.active === o) root.active = null;
            Qt.callLater(root.refresh);
        }
    }
}
