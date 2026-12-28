//@ pragma UseQApplication
//@ pragma Env QSG_RENDER_LOOP=threaded
// The KDE top bar, in Quickshell: floating acrylic pills whose panels grow out
// of them, and the notification server Plasma's panel used to host.
import Quickshell
import Quickshell.Io
import QtQuick
import qs.bar
import qs.popups
import qs.services

ShellRoot {
    Variants {
        model: Quickshell.screens
        Scope {
            id: perScreen
            required property var modelData
            Bar { screen: perScreen.modelData }
            Hub { output: perScreen.modelData }
            PopupHost { output: perScreen.modelData }
            StatusDock { output: perScreen.modelData }
        }
    }
    Toasts {}

    // qs -c acrylic ipc call panel toggle media|calendar|control|volume|network|bluetooth|display|power|notifications|menu
    IpcHandler {
        target: "panel"
        function toggle(name: string): void {
            const s = Quickshell.screens[0];
            if (name === "menu") {
                if (Panel.popup === "menu" || !AppMenu.titles.length) return Panel.close();
                AppMenu.openTitle(AppMenu.titles[0].id);
                return Panel.open("menu", s, 120);
            }
            Panel.toggle(name, s, s.width);
        }
        function close(): void { Panel.close(); }
    }
}
