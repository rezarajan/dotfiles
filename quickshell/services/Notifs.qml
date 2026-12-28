pragma Singleton
// org.freedesktop.Notifications. Plasma's panel owned this through its
// notifications applet; with the panel gone, the bar does.
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import QtQuick

Singleton {
    id: root
    property alias dnd: state.dnd
    property var toasts: []          // on screen now
    readonly property var history: [...server.trackedNotifications.values].reverse()
    readonly property int count: server.trackedNotifications.values.length

    function hideToast(n) { toasts = toasts.filter(t => t !== n); }
    function clear() {
        toasts = [];
        for (const n of [...server.trackedNotifications.values]) n.dismiss();
    }

    NotificationServer {
        id: server
        keepOnReload: true
        actionsSupported: true
        bodySupported: true
        bodyMarkupSupported: true
        imageSupported: true
        persistenceSupported: true
        onNotification: n => {
            n.tracked = true;
            n.closed.connect(() => root.hideToast(n));
            if (!root.dnd || n.urgency === NotificationUrgency.Critical)
                root.toasts = [n, ...root.toasts].slice(0, 12);
        }
    }
    FileView {
        path: Quickshell.statePath("notifications.json")
        onAdapterUpdated: writeAdapter()
        JsonAdapter {
            id: state
            property bool dnd: false
        }
    }
}
