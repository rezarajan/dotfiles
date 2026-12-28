#!/usr/bin/env python3
"""com.canonical.dbusmenu client for the bar: JSON lines on stdin/stdout.

  {"op": "target", "service": s, "path": p}  -> the top level, as id 0
  {"op": "layout", "id": n, "depth": d}      -> one submenu
  {"op": "click", "id": n}
"""
import json
import os
import sys

import dbus
from dbus.mainloop.glib import DBusGMainLoop
from gi.repository import GLib

IFACE = "com.canonical.dbusmenu"
DBusGMainLoop(set_as_default=True)
bus = dbus.SessionBus()
menu = None
match = None
pending = 0


def emit(**msg):
    print(json.dumps(msg), flush=True)


def label(text):
    # "_File" -> "File"; a doubled underscore is a literal one
    return text.replace("__", "\0").replace("_", "").replace("\0", "_")


def layout(item_id, depth=0):
    if menu is None:
        return emit(id=item_id, depth=depth, items=[])
    try:
        menu.AboutToShow(dbus.Int32(item_id), timeout=1)
    except dbus.DBusException:
        pass  # optional in the protocol
    _, root = menu.GetLayout(dbus.Int32(item_id), dbus.Int32(1),
                             dbus.Array([], signature="s"), timeout=2)
    items = []
    for cid, props, _ in root[2]:
        if not props.get("visible", True):
            continue
        items.append({
            "id": int(cid),
            "label": label(str(props.get("label", ""))),
            "separator": str(props.get("type", "")) == "separator",
            "enabled": bool(props.get("enabled", True)),
            "submenu": str(props.get("children-display", "")) == "submenu",
            "toggle": str(props.get("toggle-type", "")),
            "checked": int(props.get("toggle-state", 0)) == 1,
        })
    # hidden entries leave separators at the ends or doubled up
    tidy = []
    for item in items:
        if not (item["separator"] and (not tidy or tidy[-1]["separator"])):
            tidy.append(item)
    while tidy and tidy[-1]["separator"]:
        tidy.pop()
    emit(id=item_id, depth=depth, items=tidy)


def refresh():
    global pending
    pending = 0
    try:
        layout(0)
    except dbus.DBusException as e:
        print(e, file=sys.stderr)
        emit(id=0, depth=0, items=[])
    return False


def changed(*_):
    global pending
    if not pending:
        pending = GLib.timeout_add(150, refresh)


def handle(cmd):
    global menu, match
    if cmd["op"] == "target":
        if match:
            match.remove()
            match = None
        menu = None
        if cmd["service"] and cmd["path"]:
            menu = dbus.Interface(
                bus.get_object(cmd["service"], cmd["path"], introspect=False), IFACE)
            match = bus.add_signal_receiver(
                changed, "LayoutUpdated", IFACE, cmd["service"], cmd["path"])
        refresh()
    elif cmd["op"] == "layout":
        layout(cmd["id"], cmd.get("depth", 0))
    elif cmd["op"] == "click" and menu is not None:
        menu.Event(dbus.Int32(cmd["id"]), "clicked",
                   dbus.String("", variant_level=1), dbus.UInt32(0), timeout=2)


buffer = b""


def read(fd, _):
    global buffer
    data = os.read(fd, 65536)
    if not data:
        loop.quit()
        return False
    *lines, buffer = (buffer + data).split(b"\n")
    for line in lines:
        try:
            handle(json.loads(line))
        except (dbus.DBusException, ValueError, KeyError) as e:
            print(e, file=sys.stderr)  # a vanished app must not end the helper
    return True


loop = GLib.MainLoop()
GLib.io_add_watch(sys.stdin.fileno(), GLib.IO_IN | GLib.IO_HUP, read)
loop.run()
