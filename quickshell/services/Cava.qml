pragma Singleton
// Spectrum levels 0..1 at 120 Hz, only while something plays.
import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root
    readonly property int bars: 48
    property var levels: new Array(bars).fill(0)

    Process {
        command: ["cava", "-p", Quickshell.shellPath("cava.conf")]
        running: Media.playing
        onRunningChanged: if (!running) root.levels = new Array(root.bars).fill(0)
        stdout: SplitParser {
            onRead: line => root.levels = line.split(";").slice(0, root.bars).map(v => v / 1000)
        }
    }
}
