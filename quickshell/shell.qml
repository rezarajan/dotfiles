//@ pragma UseQApplication
//@ pragma Env QSG_RENDER_LOOP=threaded
// The KDE top bar, in Quickshell: floating acrylic pills, a morphing popup
// under them, and the notification server Plasma's panel used to host.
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
            PopupHost { output: perScreen.modelData }
        }
    }
    Toasts {}

    // qs -c acrylic ipc call panel toggle media|control|notifications|calendar|menu
    IpcHandler {
        target: "panel"
        function toggle(name: string): void {
            const s = Quickshell.screens[0];
            if (name === "menu") {
                if (Panel.popup === "menu" || !AppMenu.titles.length) return Panel.close();
                AppMenu.openTitle(AppMenu.titles[0].id);
                return Panel.open("menu", s, 120);
            }
            Panel.toggle(name, s, name === "calendar" ? s.width / 2 : s.width);
        }
        function close(): void { Panel.close(); }
    }
}
