// The global menu: submenus open as columns to the right.
import QtQuick
import qs
import qs.components
import qs.services

Item {
    id: root
    property var host: null
    readonly property real column: 260
    readonly property real tallest: (host?.height ?? 900) - 2 * Theme.gap
    implicitWidth: Math.max(1, AppMenu.stack.length) * column
    implicitHeight: {
        let h = 0;
        for (const level of AppMenu.stack)
            h = Math.max(h, level.items.reduce((sum, i) => sum + (i.separator ? 9 : 28), 12));
        return Math.min(h, tallest);
    }

    Repeater {
        model: AppMenu.stack.length
        Flickable {
            id: level
            required property int index
            readonly property var entries: AppMenu.stack[index]?.items ?? []
            x: index * root.column
            width: root.column
            height: root.implicitHeight
            contentHeight: items.implicitHeight + 12
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            opacity: 0
            Component.onCompleted: opacity = 1
            Behavior on opacity { NumberAnimation { duration: Theme.move } }

            Rectangle { visible: level.index > 0; width: 1; height: level.contentHeight; color: Theme.hairline }
            Column {
                id: items
                x: 6; y: 6
                width: parent.width - 12
                Repeater {
                    model: level.entries
                    Item {
                        id: entry
                        required property var modelData
                        readonly property bool open: AppMenu.stack[level.index + 1]?.parent === modelData.id
                        width: items.width
                        height: modelData.separator ? 9 : 28
                        Rectangle {
                            visible: entry.modelData.separator
                            x: 8; y: 4; width: parent.width - 16; height: 1
                            color: Theme.hairline
                        }
                        Rectangle {
                            visible: !entry.modelData.separator
                            anchors.fill: parent
                            radius: 8
                            color: (area.containsMouse && entry.modelData.enabled) || entry.open
                                ? Qt.alpha(Theme.accent, 0.22) : "transparent"
                            Behavior on color { Fade {} }
                            Glyph { x: 6; height: parent.height; text: entry.modelData.checked ? "󰄬" : ""; color: Theme.accent; font.pixelSize: 13 }
                            Label {
                                x: 26; height: parent.height; width: parent.width - 48
                                text: entry.modelData.label
                                opacity: entry.modelData.enabled ? 1 : 0.4
                            }
                            Glyph { anchors.right: parent.right; anchors.rightMargin: 4; height: parent.height; visible: entry.modelData.submenu; text: "󰅂"; color: Theme.fgDim }
                        }
                        Timer {
                            interval: 140
                            running: area.containsMouse && !entry.modelData.separator
                            onTriggered: {
                                if (entry.modelData.submenu && entry.modelData.enabled) {
                                    if (!entry.open) AppMenu.openSub(entry.modelData.id, level.index + 1);
                                } else AppMenu.stack = AppMenu.stack.slice(0, level.index + 1);
                            }
                        }
                        MouseArea {
                            id: area
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: {
                                const m = entry.modelData;
                                if (m.separator || !m.enabled) return;
                                if (m.submenu) AppMenu.openSub(m.id, level.index + 1);
                                else AppMenu.trigger(m.id);
                            }
                        }
                    }
                }
            }
        }
    }
}
