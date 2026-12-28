pragma Singleton
// Design tokens. Colours come from themes/<ColorScheme>.json (generated from
// the palettes); the scheme is whatever kdeglobals says, live.
import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root

    // kdeglobals wins; a global theme applied by KDE only writes the
    // kdedefaults layer under it
    property string userScheme: ""
    property string defaultScheme: ""
    readonly property string scheme: userScheme || defaultScheme || "Everforest"
    readonly property string configHome: Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config"
    property var t: ({})

    // A light/dark or palette switch cross-fades. One animated number rather
    // than a Behavior per colour: Behaviors inside a Singleton crash
    // Quickshell 0.3.2 while it is being created.
    property var previous: ({})
    property real fade: 1
    NumberAnimation { id: crossfade; target: root; property: "fade"; from: 0; to: 1; duration: root.slow }
    function load(next) {
        previous = t;
        fade = 0;
        t = next;
        crossfade.restart();
    }
    function blend(name, fallback) {
        const to = Qt.color(t[name] ?? fallback);
        const from = Qt.color(previous[name] ?? t[name] ?? fallback);
        const f = fade;
        return Qt.rgba(from.r + (to.r - from.r) * f, from.g + (to.g - from.g) * f,
                       from.b + (to.b - from.b) * f, 1);
    }

    readonly property bool dark: t.dark ?? true
    readonly property color bg: blend("bg", "#232a2e")
    readonly property color surface: blend("surface", "#2f383b")
    readonly property color surfaceHover: blend("surfaceHover", "#3a4447")
    readonly property color fg: blend("fg", "#d3c6aa")
    readonly property color fgDim: blend("fgDim", "#9da9a0")
    readonly property color accent: blend("accent", "#a7c080")
    readonly property color accentAlt: blend("accentAlt", "#83c092")
    readonly property color onAccent: blend("onAccent", "#2d353b")
    readonly property color negative: blend("negative", "#e67e80")
    readonly property color neutral: blend("neutral", "#e69875")
    readonly property color positive: blend("positive", "#a7c080")
    readonly property color panel: Qt.alpha(bg, t.panelAlpha ?? 0.65)
    readonly property color popup: Qt.alpha(bg, t.popupAlpha ?? 0.72)
    readonly property color hairline: Qt.alpha(fg, 0.08)
    readonly property color shadow: Qt.rgba(0, 0, 0, 0.3)    // under floating panes
    // tiles and rows drawn on top of the acrylic stay translucent
    readonly property color tile: Qt.alpha(fg, 0.07)
    readonly property color tileHover: Qt.alpha(fg, 0.13)
    readonly property string otherLookAndFeel: t.otherLookAndFeel ?? ""

    readonly property string font: "Inter"
    readonly property string iconFont: "Symbols Nerd Font"
    readonly property int fontSize: 13

    readonly property int barHeight: 32
    readonly property int gap: 6
    readonly property int radius: 12

    // motion: quick for hover, emphasised for anything that travels
    readonly property int quick: 90
    readonly property int move: 200
    readonly property int slow: 260
    readonly property var curve: [0.2, 0.0, 0.0, 1.0, 1.0, 1.0]

    function schemeIn(text) {
        return text.match(/^ColorScheme=(.+)$/m)?.[1].trim() ?? "";
    }
    FileView {
        path: root.configHome + "/kdeglobals"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.userScheme = root.schemeIn(text())
    }
    FileView {
        path: root.configHome + "/kdedefaults/kdeglobals"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.defaultScheme = root.schemeIn(text())
    }
    FileView {
        path: Quickshell.shellPath("themes/" + root.scheme + ".json")
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.load(JSON.parse(text()))
    }
}
