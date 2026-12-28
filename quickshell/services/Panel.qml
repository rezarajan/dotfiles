pragma Singleton
// Which popup is open, where, and the hover tooltip.
import Quickshell
import QtQuick

Singleton {
    property string popup: ""       // "" | media | calendar | control | notifications | menu
    property var screen: null
    property real hubWidth: 0       // the resting middle pills, for the bar to avoid
    property real anchorX: 0
    property string section: ""     // control centre list: "" | network | bluetooth

    function open(name, scr, x) {
        screen = scr;
        anchorX = x;
        popup = name;
    }
    // "network" and "bluetooth" are the control centre with that list open
    function toggle(name, scr, x) {
        const list = name === "network" || name === "bluetooth" ? name : "";
        if (list) name = "control";
        if (popup === name && screen === scr && section !== list) {
            section = list;
            return;
        }
        section = list;
        if (popup === name && screen === scr && name !== "menu") close();
        else open(name, scr, x);
    }
    function close() { popup = ""; }
}
