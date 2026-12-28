pragma Singleton
// Which popup is open, where, and the hover tooltip.
import Quickshell
import QtQuick

Singleton {
    property string popup: ""       // "" | media | calendar | control | volume | network | bluetooth | display | power | notifications | menu
    property var screen: null
    property real hubWidth: 0       // the resting middle pills, for the bar to avoid
    property real anchorX: 0
    property string section: ""     // list expanded in the control centre: "" | network | bluetooth

    function open(name, scr, x) {
        screen = scr;
        popup = name;
        anchorX = x;
    }
    function toggle(name, scr, x) {
        section = "";
        if (popup === name && screen === scr && name !== "menu") close();
        else open(name, scr, x);
    }
    function close() { popup = ""; }
}
