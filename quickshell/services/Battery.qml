pragma Singleton
// The machine's own battery, from UPower. A desktop has none, and a mouse's or
// headset's does not count, so `present` is false there.
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import QtQuick

Singleton {
    id: root

    readonly property var device: UPower.displayDevice
    readonly property bool present: device?.isLaptopBattery ?? false
    readonly property real level: device?.percentage ?? 0      // 0..1
    readonly property int percent: Math.round(level * 100)
    readonly property bool pluggedIn: present && !UPower.onBattery

    // the firmware's charge limit in percent, 100 when there is none
    property int limit: 100
    readonly property bool limited: limit < 100

    readonly property bool charging: device?.state === UPowerDeviceState.Charging
    readonly property bool full: device?.state === UPowerDeviceState.FullyCharged && !limited
    // plugged in, not charging, and at the limit (some firmware stops a little short)
    readonly property bool held: pluggedIn && !charging && limited && percent >= limit - 2
    readonly property bool low: present && !pluggedIn && percent <= 20

    // seconds, 0 when unknown. UPower's estimate runs to 100 %, so up to a
    // limit it is worked out from the charging rate
    readonly property real timeLeft: {
        if (!charging) return pluggedIn ? 0 : device?.timeToEmpty ?? 0;
        if (!limited) return device.timeToFull;
        const wanted = device.energyCapacity * limit / 100 - device.energy;
        const rate = Math.abs(device.changeRate);
        return wanted > 0 && rate > 0 ? wanted / rate * 3600 : 0;
    }
    function duration(seconds) {
        const minutes = Math.max(1, Math.round(seconds / 60));
        return minutes < 60 ? minutes + " min" : Math.floor(minutes / 60) + " h " + minutes % 60 + " min";
    }

    readonly property string status: full ? "Fully charged"
        : held ? "Held at the " + limit + "% limit"
        : charging ? (limited ? "Charging to " + limit + "%" : "Charging")
        : pluggedIn ? "Plugged in, not charging"
        : "On battery"
    readonly property string estimate: !timeLeft ? ""
        : charging ? duration(timeLeft) + (limited ? " to " + limit + "%" : " to full")
        : duration(timeLeft) + " left"

    readonly property string icon: {
        if (full || held || (pluggedIn && !charging)) return "󰚥";
        const step = Math.min(10, Math.max(0, Math.round(level * 10)));
        return (charging ? ["󰢟", "󰢜", "󰂆", "󰂇", "󰂈", "󰢝", "󰂉", "󰢞", "󰂊", "󰂋", "󰂅"]
            : ["󰂎", "󰁺", "󰁻", "󰁼", "󰁽", "󰁾", "󰁿", "󰂀", "󰂁", "󰂂", "󰁹"])[step];
    }

    // the limit changes rarely and sysfs sends no notice: read it again when
    // the charger does something, and when the panel is opened
    function refresh() { threshold.running = true; }
    onPluggedInChanged: refresh()
    onChargingChanged: refresh()
    Component.onCompleted: refresh()
    Process {
        id: threshold
        command: ["sh", "-c", "cat /sys/class/power_supply/*/charge_control_end_threshold 2>/dev/null | head -n1"]
        stdout: StdioCollector {
            onStreamFinished: {
                const found = parseInt(text);
                root.limit = found > 0 && found <= 100 ? found : 100;
            }
        }
    }
}
