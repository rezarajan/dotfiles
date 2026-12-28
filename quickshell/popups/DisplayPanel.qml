// Display: brightness, refresh rate and scale per screen, night light, screen off.
import Quickshell
import QtQuick
import qs
import qs.components
import qs.services

Item {
    id: root
    implicitWidth: 400
    implicitHeight: column.implicitHeight + 32

    readonly property bool shown: Panel.popup === "display"
    onShownChanged: if (shown) Display.refresh()

    Column {
        id: column
        x: 16; y: 16
        width: parent.width - 32
        spacing: 14

        Repeater {
            model: Display.outputs
            Column {
                id: screen
                required property var modelData
                readonly property var mode: modelData.modes.find(m => m.id === modelData.currentModeId)
                // a KDE level carries no connector: match those by position
                readonly property var level: Display.levels.find(l => l.connector === modelData.name)
                    ?? (Display.levels.some(l => l.connector) ? null : Display.levels[Display.outputs.indexOf(modelData)] ?? null)
                // one mode per whole refresh rate at the current resolution
                readonly property var rates: {
                    const by = {};
                    for (const m of modelData.modes)
                        if (mode && m.size.width === mode.size.width && m.size.height === mode.size.height) {
                            const hz = Math.round(m.refreshRate);
                            if (!by[hz] || m.id === mode.id) by[hz] = m.id;
                        }
                    return Object.keys(by).map(Number).sort((a, b) => a - b).map(hz => ({ label: hz + " Hz", value: by[hz] }));
                }
                width: column.width
                spacing: 8

                Item {
                    width: parent.width; height: 18
                    Label { height: parent.height; text: screen.level?.label || screen.modelData.name; font.weight: Font.DemiBold }
                    Label {
                        anchors.right: parent.right; height: parent.height
                        text: screen.mode ? screen.mode.size.width + " × " + screen.mode.size.height : ""
                        color: Theme.fgDim; font.pixelSize: 11
                    }
                }
                Row {
                    visible: screen.level !== null
                    width: parent.width
                    spacing: 6
                    Glyph { width: 32; height: 24; text: "󰃠" }
                    Slider {
                        width: parent.width - 92
                        anchors.verticalCenter: parent.verticalCenter
                        value: screen.level?.value ?? 0
                        onMoved: v => Display.setLevel(screen.level.id, v)
                    }
                    Label {
                        width: 42; height: 24
                        horizontalAlignment: Text.AlignRight
                        text: Math.round((screen.level?.value ?? 0) * 100) + "%"
                        font.pixelSize: 11; font.features: ({ "tnum": 1 })
                    }
                }
                Segments {
                    visible: screen.rates.length > 1
                    width: parent.width
                    choices: screen.rates
                    current: screen.modelData.currentModeId
                    onPicked: id => Display.configure(screen.modelData.name, "mode." + id)
                }
                Segments {
                    width: parent.width
                    choices: [1, 1.25, 1.5, 1.75, 2].map(s => ({ label: s * 100 + "%", value: s }))
                    current: screen.modelData.scale
                    onPicked: s => Display.configure(screen.modelData.name, "scale." + s)
                }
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
