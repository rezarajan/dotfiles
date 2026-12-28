// Display: brightness of every screen, refresh rate and scale of one, night light, screen off.
import Quickshell
import QtQuick
import qs
import qs.components
import qs.services

Item {
    id: root
    implicitWidth: 400
    implicitHeight: column.implicitHeight + 32

    property string screenName: ""  // the screen this drawer is on
    property string picked: ""      // another one, chosen by hand
    readonly property var selected: Display.outputs.find(o => o.name === picked)
        ?? Display.outputs.find(o => o.name === screenName) ?? Display.outputs[0] ?? null
    readonly property var mode: selected?.modes.find(m => m.id === selected.currentModeId) ?? null
    // one mode per whole refresh rate at the current resolution
    readonly property var rates: {
        const by = {};
        for (const m of selected?.modes ?? [])
            if (mode && m.size.width === mode.size.width && m.size.height === mode.size.height) {
                const hz = Math.round(m.refreshRate);
                if (!by[hz] || m.id === mode.id) by[hz] = m.id;
            }
        return Object.keys(by).map(Number).sort((a, b) => a - b).map(hz => ({ label: hz + " Hz", value: by[hz] }));
    }

    readonly property bool shown: Panel.popup === "display" && Panel.screen?.name === screenName
    onShownChanged: if (!shown) picked = ""
    // only once the tab has slid in: talking to a monitor over DDC drops frames
    Timer { interval: 800; running: root.shown; onTriggered: Display.refresh() }

    Column {
        id: column
        x: 16; y: 16
        width: parent.width - 32
        spacing: 14

        // every screen's brightness together: it is what gets changed most
        Repeater {
            model: Display.levels.length
            Column {
                id: light
                required property int index
                readonly property var level: Display.levels[index]
                // two of the same model are told apart by their port
                readonly property bool twin: Display.levels.filter(l => l.label === level?.label).length > 1
                width: column.width
                spacing: 4
                Label {
                    visible: Display.levels.length > 1
                    text: (light.level?.label ?? "") + (light.twin ? " · " + light.level.connector : "")
                    color: Theme.fgDim; font.pixelSize: 11
                }
                Row {
                    width: parent.width
                    spacing: 6
                    Glyph { width: 32; height: 24; text: "󰃠" }
                    Slider {
                        width: parent.width - 92
                        anchors.verticalCenter: parent.verticalCenter
                        value: light.level?.value ?? 0
                        onMoved: v => Display.setLevel(light.level.id, v)
                    }
                    Label {
                        width: 42; height: 24
                        horizontalAlignment: Text.AlignRight
                        text: Math.round((light.level?.value ?? 0) * 100) + "%"
                        font.pixelSize: 11; font.features: ({ "tnum": 1 })
                    }
                }
            }
        }

        // refresh rate and scale, one screen at a time
        Segments {
            visible: Display.outputs.length > 1
            width: parent.width
            choices: [...Display.outputs].sort((a, b) => a.pos.x - b.pos.x || a.pos.y - b.pos.y)
                .map(o => ({ label: o.name, icon: "󰍹", value: o.name }))
            current: root.selected?.name
            onPicked: name => root.picked = name
        }
        Column {
            visible: root.selected !== null
            width: parent.width
            spacing: 8

            Item {
                width: parent.width; height: 18
                Label { height: parent.height; text: Display.outputs.length > 1 ? "Resolution" : root.selected?.name ?? ""; font.weight: Font.DemiBold }
                Label {
                    anchors.right: parent.right; height: parent.height
                    text: root.mode ? root.mode.size.width + " × " + root.mode.size.height : ""
                    color: Theme.fgDim; font.pixelSize: 11
                }
            }
            Segments {
                visible: root.rates.length > 1
                width: parent.width
                choices: root.rates
                current: root.selected?.currentModeId
                onPicked: id => Display.configure(root.selected.name, "mode." + id)
            }
            Segments {
                width: parent.width
                choices: [1, 1.25, 1.5, 1.75, 2].map(s => ({ label: s * 100 + "%", value: s }))
                current: root.selected?.scale
                onPicked: s => Display.setScale(root.selected.name, s)
            }
        }

        Grid {
            width: parent.width
            columns: 2
            spacing: 8
            readonly property real cell: (width - spacing) / 2

            Tile {
                width: parent.cell
                icon: "󰛨"
                title: "Night light"
                detail: Display.nightLight ? "On" : "Off"
                on: Display.nightLight
                onClicked: Display.toggleNight()
            }
            Tile {
                width: parent.cell
                icon: "󰶐"
                title: "Screen off"
                detail: "Until you move"
                onClicked: { Panel.close(); Display.screenOff(); }
            }
        }

        IconButton {
            anchors.right: parent.right
            icon: "󰒓"; tip: "Display settings"
            onClicked: { Quickshell.execDetached(["systemsettings", "kcm_kscreen"]); Panel.close(); }
        }
    }
}
