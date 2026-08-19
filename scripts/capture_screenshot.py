#!/usr/bin/env python3
"""Capture a real screenshot of the running GTK window."""

from __future__ import annotations

import sys
from pathlib import Path

import gi

gi.require_version("Gtk", "3.0")
gi.require_version("Gdk", "3.0")
from gi.repository import Gdk, Gio, GLib, Gtk

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))
import manager  # noqa: E402
import meta  # noqa: E402

OUT = ROOT / "assets" / "screenshots" / "main-window.png"


def capture(win: Gtk.Window) -> bool:
    while Gtk.events_pending():
        Gtk.main_iteration()
    gdk_win = win.get_window()
    if gdk_win is None:
        return False
    alloc = win.get_allocation()
    pixbuf = Gdk.pixbuf_get_from_window(gdk_win, 0, 0, max(alloc.width, 1), max(alloc.height, 1))
    if pixbuf is None:
        return False
    OUT.parent.mkdir(parents=True, exist_ok=True)
    pixbuf.savev(str(OUT), "png", [], [])
    print(OUT)
    return True


def main() -> int:
    app = Gtk.Application(
        application_id=f"{meta.APP_ID}.screenshot",
        flags=Gio.ApplicationFlags.NON_UNIQUE,
    )

    def on_activate(_app):
        win = manager.ManagerWindow(app)
        win.show_all()
        win.present()

        def shot():
            capture(win)
            app.quit()
            return False

        GLib.timeout_add(800, shot)

    app.connect("activate", on_activate)
    app.run([])
    return 0 if OUT.exists() else 1


if __name__ == "__main__":
    raise SystemExit(main())
