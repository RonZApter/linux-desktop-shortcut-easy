#!/usr/bin/env python3
"""Desktop Shortcut Manager — GTK 3 UI that works across Linux desktops."""

from __future__ import annotations

import sys
from pathlib import Path

import gi

gi.require_version("Gtk", "3.0")
gi.require_version("Gio", "2.0")
from gi.repository import Gio, GLib, Gtk

sys.path.insert(0, str(Path(__file__).resolve().parent))
import dsm
import meta


def _fill_from_desktop(dialog: "CustomShortcutDialog", path: str) -> None:
    if not path.endswith(".desktop"):
        return
    try:
        kf = dsm._load_keyfile(Path(path))
    except Exception:
        return
    name = dsm._keyfile_string(kf, "Name", locale=True)
    command = dsm._keyfile_string(kf, "Exec")
    icon = dsm._keyfile_string(kf, "Icon")
    if name:
        dialog.name_entry.set_text(name)
    if command:
        dialog.command_entry.set_text(command)
    if icon:
        dialog.icon_entry.set_text(icon)


class CustomShortcutDialog(Gtk.Dialog):
    def __init__(self, parent: Gtk.Window):
        super().__init__(title="New Desktop Shortcut", transient_for=parent, modal=True)
        self.set_default_size(520, 360)
        self.add_buttons(
            "_Cancel", Gtk.ResponseType.CANCEL,
            "Create", Gtk.ResponseType.OK,
        )
        self.set_default_response(Gtk.ResponseType.OK)
        box = self.get_content_area()
        box.set_spacing(8)
        box.set_margin_top(12)
        box.set_margin_bottom(12)
        box.set_margin_start(12)
        box.set_margin_end(12)
        grid = Gtk.Grid(column_spacing=8, row_spacing=8)
        box.pack_start(grid, True, True, 0)

        self.name_entry = Gtk.Entry()
        self.command_entry = Gtk.Entry()
        self.icon_entry = Gtk.Entry()
        self.icon_entry.set_text("application-x-executable")
        self.cwd_entry = Gtk.Entry()
        self.terminal = Gtk.CheckButton(label="Run in Terminal")

        self._add_row(grid, 0, "Name", self.name_entry)
        self._add_browse_row(grid, 1, "Command / Executable", self.command_entry, self._browse_command)
        self._add_browse_row(grid, 2, "Icon", self.icon_entry, self._browse_icon)
        self._add_browse_row(grid, 3, "Working Directory", self.cwd_entry, self._browse_cwd, optional=True)
        grid.attach(self.terminal, 1, 4, 2, 1)

        self.error = Gtk.Label(xalign=0)
        self.error.set_line_wrap(True)
        box.pack_start(self.error, False, False, 0)
        self.show_all()

    def _add_row(self, grid: Gtk.Grid, row: int, label: str, widget: Gtk.Widget) -> None:
        grid.attach(Gtk.Label(label=label, xalign=0), 0, row, 1, 1)
        widget.set_hexpand(True)
        grid.attach(widget, 1, row, 2, 1)

    def _add_browse_row(
        self,
        grid: Gtk.Grid,
        row: int,
        label: str,
        entry: Gtk.Entry,
        handler,
        optional: bool = False,
    ) -> None:
        text = f"{label} (optional)" if optional else label
        grid.attach(Gtk.Label(label=text, xalign=0), 0, row, 1, 1)
        entry.set_hexpand(True)
        button = Gtk.Button(label="Browse")
        button.connect("clicked", handler)
        grid.attach(entry, 1, row, 1, 1)
        grid.attach(button, 2, row, 1, 1)

    def _choose(self, title: str, folder: bool = False, images: bool = False) -> str | None:
        action = Gtk.FileChooserAction.SELECT_FOLDER if folder else Gtk.FileChooserAction.OPEN
        chooser = Gtk.FileChooserNative.new(title, self, action, "_Select", "_Cancel")
        if images:
            filt = Gtk.FileFilter()
            filt.set_name("Images")
            for pat in ("*.png", "*.svg", "*.xpm", "*.jpg", "*.jpeg", "*.webp"):
                filt.add_pattern(pat)
            chooser.add_filter(filt)
        try:
            if chooser.run() == Gtk.ResponseType.ACCEPT:
                return chooser.get_filename()
        finally:
            chooser.destroy()
        return None

    def _browse_command(self, _button: Gtk.Button) -> None:
        path = self._choose("Choose executable")
        if not path:
            return
        quoted = dsm.shell_quote(path) if " " in path else path
        self.command_entry.set_text(quoted)
        if not self.name_entry.get_text().strip():
            self.name_entry.set_text(Path(path).stem)
        _fill_from_desktop(self, path)

    def _browse_icon(self, _button: Gtk.Button) -> None:
        path = self._choose("Choose icon", images=True)
        if path:
            self.icon_entry.set_text(path)

    def _browse_cwd(self, _button: Gtk.Button) -> None:
        path = self._choose("Choose working directory", folder=True)
        if path:
            self.cwd_entry.set_text(path)

    def create_shortcut(self) -> Path | None:
        try:
            path, _created = dsm.add_from_command(
                self.name_entry.get_text(),
                self.command_entry.get_text(),
                icon=self.icon_entry.get_text(),
                working_directory=self.cwd_entry.get_text(),
                terminal=self.terminal.get_active(),
            )
            return path
        except Exception as exc:  # noqa: BLE001
            self.error.set_text(str(exc))
            return None


class ManagerWindow(Gtk.ApplicationWindow):
    def __init__(self, app: Gtk.Application):
        super().__init__(application=app, title=meta.APP_NAME)
        self.set_default_size(720, 640)
        self.set_icon_name(meta.APP_ID)
        self._apps = dsm.listed_apps()

        outer = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=0)
        self.add(outer)

        header = Gtk.HeaderBar()
        header.set_show_close_button(True)
        header.set_title(meta.APP_NAME)
        new_btn = Gtk.Button(label="New shortcut")
        new_btn.get_style_context().add_class("suggested-action")
        new_btn.connect("clicked", self._open_custom)
        header.pack_start(new_btn)

        menu_btn = Gtk.MenuButton()
        menu_btn.set_tooltip_text("Menu")
        menu = Gtk.Menu()
        about_item = Gtk.MenuItem(label="About")
        about_item.connect("activate", self._on_about)
        support_item = Gtk.MenuItem(label="Support this project")
        support_item.connect("activate", self._on_support)
        bug_item = Gtk.MenuItem(label="Report a bug")
        bug_item.connect("activate", lambda *_: self._open_url(meta.BUG_URL))
        github_item = Gtk.MenuItem(label="GitHub")
        github_item.connect("activate", lambda *_: self._open_url(meta.HOMEPAGE))
        for item in (about_item, support_item, bug_item, github_item):
            menu.append(item)
        menu.show_all()
        menu_btn.set_popup(menu)
        header.pack_end(menu_btn)
        self.set_titlebar(header)

        self.search = Gtk.SearchEntry()
        self.search.set_placeholder_text("Search applications")
        self.search.set_margin_start(12)
        self.search.set_margin_end(12)
        self.search.set_margin_top(8)
        self.search.set_margin_bottom(8)
        self.search.connect("search-changed", lambda *_: self._rebuild())
        outer.pack_start(self.search, False, False, 0)

        scrolled = Gtk.ScrolledWindow()
        scrolled.set_vexpand(True)
        self.listbox = Gtk.ListBox()
        self.listbox.set_selection_mode(Gtk.SelectionMode.NONE)
        self.listbox.set_margin_start(12)
        self.listbox.set_margin_end(12)
        self.listbox.set_margin_bottom(12)
        scrolled.add(self.listbox)
        outer.pack_start(scrolled, True, True, 0)

        self.status = Gtk.Label(xalign=0)
        self.status.set_margin_start(16)
        self.status.set_margin_bottom(10)
        outer.pack_start(self.status, False, False, 0)
        self._rebuild()

    def _open_custom(self, _button: Gtk.Button) -> None:
        dialog = CustomShortcutDialog(self)
        try:
            if dialog.run() == Gtk.ResponseType.OK:
                while dialog.create_shortcut() is None:
                    if dialog.run() != Gtk.ResponseType.OK:
                        break
                self._rebuild()
        finally:
            dialog.destroy()

    def _rebuild(self) -> None:
        for child in list(self.listbox.get_children()):
            self.listbox.remove(child)

        query = (self.search.get_text() or "").casefold()
        visible = 0
        on_desktop = 0
        for app in self._apps:
            name = app.get_display_name() or app.get_name() or ""
            app_id = app.get_id() or ""
            if query and query not in name.casefold() and query not in app_id.casefold():
                continue
            launcher = dsm.launcher_for_app(app)
            if launcher:
                on_desktop += 1
            visible += 1
            self.listbox.add(self._row_for(app, name, launcher))

        self.status.set_text(
            f"{visible} applications · {on_desktop} on desktop · {dsm.desktop_dir()}"
        )
        self.listbox.show_all()

    def _row_for(self, app, name: str, launcher: Path | None) -> Gtk.ListBoxRow:
        row = Gtk.ListBoxRow()
        box = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=12)
        box.set_margin_start(12)
        box.set_margin_end(12)
        box.set_margin_top(8)
        box.set_margin_bottom(8)

        image = Gtk.Image()
        image.set_pixel_size(32)
        gicon = app.get_icon()
        if gicon:
            image.set_from_gicon(gicon, Gtk.IconSize.DND)
        else:
            image.set_from_icon_name("application-x-executable", Gtk.IconSize.DND)

        labels = Gtk.Box(orientation=Gtk.Orientation.VERTICAL)
        title = Gtk.Label(label=name, xalign=0)
        subtitle = Gtk.Label(label=app.get_id() or "", xalign=0)
        subtitle.get_style_context().add_class("dim-label")
        labels.pack_start(title, False, False, 0)
        labels.pack_start(subtitle, False, False, 0)

        button = Gtk.Button()
        if launcher:
            button.set_label("Remove from Desktop")
            button.connect("clicked", self._on_remove, launcher)
        else:
            button.set_label("Add to Desktop")
            button.get_style_context().add_class("suggested-action")
            button.connect("clicked", self._on_add, app)

        box.pack_start(image, False, False, 0)
        box.pack_start(labels, True, True, 0)
        box.pack_start(button, False, False, 0)
        row.add(box)
        return row

    def _on_add(self, _button: Gtk.Button, app) -> None:
        dsm.add_appinfo(app)
        self._rebuild()

    def _on_remove(self, _button: Gtk.Button, launcher: Path) -> None:
        dsm.remove_launcher(launcher)
        self._rebuild()

    def _open_url(self, url: str) -> None:
        if not url:
            return
        try:
            Gtk.show_uri_on_window(self, url, 0)
        except Exception:
            Gio.AppInfo.launch_default_for_uri(url, None)

    def _on_about(self, *_args) -> None:
        dialog = Gtk.AboutDialog(transient_for=self, modal=True)
        dialog.set_program_name(meta.APP_NAME)
        dialog.set_version(meta.VERSION)
        dialog.set_comments(meta.DESCRIPTION)
        dialog.set_copyright(f"Developed by {meta.DEVELOPER}")
        dialog.set_authors([meta.DEVELOPER])
        try:
            dialog.set_license_type(Gtk.License.MIT_X11)
        except Exception:
            dialog.set_license("MIT License")
        dialog.set_website(meta.HOMEPAGE)
        dialog.set_website_label("GitHub")
        dialog.set_logo_icon_name(meta.APP_ID)
        dialog.run()
        dialog.destroy()

    def _on_support(self, *_args) -> None:
        text = (
            f"{meta.APP_NAME} is free, open source, and has no ads or accounts.\n\n"
            "Optional donations keep development going.\n\n"
            f"GitHub Sponsors:\n{meta.SPONSORS_URL}"
        )
        if meta.KOFI_URL:
            text += f"\n\nKo-fi / Buy Me a Coffee:\n{meta.KOFI_URL}"
        dialog = Gtk.MessageDialog(
            transient_for=self,
            modal=True,
            message_type=Gtk.MessageType.INFO,
            buttons=Gtk.ButtonsType.CLOSE,
            text="Support this project",
        )
        dialog.format_secondary_text(text)
        github = dialog.add_button("GitHub Sponsors", Gtk.ResponseType.YES)
        github.connect("clicked", lambda *_: self._open_url(meta.SPONSORS_URL))
        dialog.run()
        dialog.destroy()


class ManagerApp(Gtk.Application):
    def __init__(self):
        super().__init__(
            application_id=meta.APP_ID,
            flags=Gio.ApplicationFlags.FLAGS_NONE,
        )

    def do_activate(self):
        win = self.props.active_window
        if not win:
            win = ManagerWindow(self)
        win.show_all()
        win.present()


def main() -> int:
    if not dsm.HAS_GI:
        print("error: python3-gi and GTK 3 are required.", file=sys.stderr)
        return 1
    try:
        gi.require_version("Gtk", "3.0")
    except ValueError:
        print("error: GTK 3 (gir1.2-gtk-3.0) is required.", file=sys.stderr)
        return 1
    Gtk.Window.set_default_icon_name(meta.APP_ID)
    return ManagerApp().run(sys.argv)


if __name__ == "__main__":
    sys.exit(main())
