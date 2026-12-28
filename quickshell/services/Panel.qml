pragma Singleton
// Which popup is open, where, and the hover tooltip.
import Quickshell
import QtQuick

Singleton {
    property string popup: ""       // "" | media | control | notifications | calendar | menu
    property var screen: null
    property real anchorX: 0

    function open(name, scr, x) {
        screen = scr;
        anchorX = x;
        popup = name;
    }
    function toggle(name, scr, x) {
        if (popup === name && screen === scr && name !== "menu") close();
        else open(name, scr, x);
    }
    function close() { popup = ""; }
}
