#!/usr/bin/env python3
"""Create, trust, and remove desktop launchers on Linux."""

from __future__ import annotations

import argparse
import os
import re
import shlex
import shutil
import subprocess
import sys
import time
from pathlib import Path

from meta import APP_NAME, VERSION

APP_ID_KEY = "X-DSM-Id"

try:
    import gi

    gi.require_version("Gio", "2.0")
    gi.require_version("GLib", "2.0")
    from gi.repository import Gio, GLib

    HAS_GI = True
except (ImportError, ValueError, Exception):  # pragma: no cover - optional runtime
    Gio = None  # type: ignore[assignment]
    GLib = None  # type: ignore[assignment]
    HAS_GI = False


def gnome_like() -> bool:
    text = " ".join(
        (
            os.environ.get("XDG_CURRENT_DESKTOP", ""),
            os.environ.get("DESKTOP_SESSION", ""),
            os.environ.get("XDG_SESSION_DESKTOP", ""),
        )
    ).lower()
    return any(
        name in text
        for name in ("gnome", "unity", "ubuntu", "cinnamon", "budgie", "pantheon", "pop")
    )


def share_dir() -> Path:
    return Path(os.environ.get("XDG_DATA_HOME", Path.home() / ".local" / "share"))


def config_dir() -> Path:
    return Path(os.environ.get("XDG_CONFIG_HOME", Path.home() / ".config"))


def desktop_dir() -> Path:
    if shutil.which("xdg-user-dir"):
        try:
            out = subprocess.check_output(
                ["xdg-user-dir", "DESKTOP"], text=True, stderr=subprocess.DEVNULL
            ).strip()
            if out and out != Path.home().as_posix():
                path = Path(out)
                path.mkdir(parents=True, exist_ok=True)
                return path
        except (OSError, subprocess.CalledProcessError):
            pass

    user_dirs = config_dir() / "user-dirs.dirs"
    if user_dirs.is_file():
        for line in user_dirs.read_text(encoding="utf-8", errors="replace").splitlines():
            if line.startswith("XDG_DESKTOP_DIR="):
                raw = line.split("=", 1)[1].strip().strip('"')
                raw = raw.replace("$HOME", str(Path.home()))
                path = Path(raw)
                path.mkdir(parents=True, exist_ok=True)
                return path

    path = Path.home() / "Desktop"
    path.mkdir(parents=True, exist_ok=True)
    return path


def notify(title: str, body: str) -> None:
    if shutil.which("notify-send"):
        subprocess.run(
                    ["notify-send", f"--app-name={APP_NAME}", title, body],
            check=False,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
        )


def shell_quote(value: str) -> str:
    if HAS_GI:
        return GLib.shell_quote(value)
    return shlex.quote(value)


def _safe_filename(name: str) -> str:
    cleaned = re.sub(r"[\\/:*?\"<>|\n\r\t]", "-", name).strip(" .")
    cleaned = re.sub(r"\s+", " ", cleaned)
    return cleaned or "Shortcut"


def _normalize_exec(exec_line: str) -> str:
    return re.sub(r"\s+%[fFuUdDnNickvm]\b", "", exec_line).strip()


def _load_keyfile(path: Path):
    if not HAS_GI:
        raise RuntimeError("PyGObject (python3-gi) is required to read .desktop files")
    kf = GLib.KeyFile()
    kf.load_from_file(
        str(path),
        GLib.KeyFileFlags.KEEP_COMMENTS | GLib.KeyFileFlags.KEEP_TRANSLATIONS,
    )
    return kf


def _keyfile_string(kf, key: str, locale: bool = False) -> str | None:
    try:
        if locale:
            return kf.get_locale_string("Desktop Entry", key, None)
        return kf.get_string("Desktop Entry", key)
    except Exception:
        return None


def mark_trusted(path: Path) -> None:
    """Make a launcher executable. Apply GNOME trusted metadata only when needed."""
    mode = path.stat().st_mode
    path.chmod(mode | 0o111)

    # KDE, XFCE and most other desktops only need the executable bit.
    if not gnome_like():
        return

    retries = 3
    if HAS_GI:
        gfile = Gio.File.new_for_path(str(path))
        for _ in range(retries):
            try:
                gfile.set_attribute_string(
                    "metadata::trusted",
                    "true",
                    Gio.FileQueryInfoFlags.NONE,
                    None,
                )
            except Exception:
                break
            time.sleep(0.1)

    if shutil.which("gio"):
        subprocess.run(
            ["gio", "set", str(path), "metadata::trusted", "true"],
            check=False,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
        )


def unique_desktop_path(name: str, dest_dir: Path | None = None) -> Path:
    dest_dir = dest_dir or desktop_dir()
    base = _safe_filename(name)
    candidate = dest_dir / f"{base}.desktop"
    n = 2
    while candidate.exists():
        candidate = dest_dir / f"{base} {n}.desktop"
        n += 1
    return candidate


def existing_launcher_for(
    *,
    app_id: str | None = None,
    exec_line: str | None = None,
    name: str | None = None,
) -> Path | None:
    dest = desktop_dir()
    want_exec = _normalize_exec(exec_line) if exec_line else None
    for path in dest.glob("*.desktop"):
        try:
            kf = _load_keyfile(path)
        except Exception:
            continue
        if app_id:
            if _keyfile_string(kf, APP_ID_KEY) == app_id or path.name == app_id:
                return path
        got_name = _keyfile_string(kf, "Name", locale=True)
        got_exec = _keyfile_string(kf, "Exec")
        if name and got_name == name:
            return path
        if want_exec and got_exec and _normalize_exec(got_exec) == want_exec:
            return path
    return None


def _write_keyfile(kf, dest: Path) -> Path:
    dest.parent.mkdir(parents=True, exist_ok=True)
    payload = kf.to_data()
    data = payload[0] if isinstance(payload, tuple) else payload
    dest.write_text(data, encoding="utf-8")
    mark_trusted(dest)
    return dest


def add_from_desktop_file(source: Path, app_id: str | None = None) -> tuple[Path, bool]:
    source = source.expanduser().resolve()
    kf = _load_keyfile(source)
    name = _keyfile_string(kf, "Name", locale=True) or source.stem
    exec_line = _keyfile_string(kf, "Exec")
    app_id = app_id or source.name
    existing = existing_launcher_for(app_id=app_id, exec_line=exec_line, name=name)
    if existing:
        mark_trusted(existing)
        return existing, False

    dest = unique_desktop_path(name)
    if dest.name != source.name:
        try:
            kf.remove_key("Desktop Entry", "DBusActivatable")
        except Exception:
            pass
    kf.set_string("Desktop Entry", APP_ID_KEY, app_id)
    if not _keyfile_string(kf, "Type"):
        kf.set_string("Desktop Entry", "Type", "Application")
    return _write_keyfile(kf, dest), True


def add_from_command(
    name: str,
    command: str,
    *,
    icon: str | None = None,
    working_directory: str | None = None,
    terminal: bool = False,
    app_id: str | None = None,
) -> tuple[Path, bool]:
    if not HAS_GI:
        raise RuntimeError("PyGObject (python3-gi) is required")
    name = name.strip()
    command = command.strip()
    if not name:
        raise ValueError("Name is required")
    if not command:
        raise ValueError("Command is required")

    existing = existing_launcher_for(app_id=app_id, exec_line=command, name=name)
    if existing:
        mark_trusted(existing)
        return existing, False

    kf = GLib.KeyFile()
    kf.set_string("Desktop Entry", "Type", "Application")
    kf.set_string("Desktop Entry", "Version", "1.0")
    kf.set_string("Desktop Entry", "Name", name)
    kf.set_string("Desktop Entry", "Exec", command)
    kf.set_string(
        "Desktop Entry",
        "Icon",
        icon.strip() if icon else "application-x-executable",
    )
    kf.set_boolean("Desktop Entry", "Terminal", bool(terminal))
    kf.set_boolean("Desktop Entry", "StartupNotify", True)
    if working_directory and working_directory.strip():
        kf.set_string("Desktop Entry", "Path", working_directory.strip())
    if app_id:
        kf.set_string("Desktop Entry", APP_ID_KEY, app_id)
    return _write_keyfile(kf, unique_desktop_path(name)), True


def add_path(target: Path) -> tuple[Path, bool]:
    target = target.expanduser()
    if not target.exists():
        raise FileNotFoundError(target)

    if target.suffix == ".desktop":
        return add_from_desktop_file(target)

    resolved = str(target.resolve())
    if target.is_dir():
        return add_from_command(
            target.name,
            f"xdg-open {shell_quote(resolved)}",
            icon="folder",
            app_id=f"path:{resolved}",
        )

    if os.access(target, os.X_OK) and target.is_file():
        return add_from_command(
            target.stem,
            shell_quote(resolved),
            icon="application-x-executable",
            working_directory=str(target.parent),
            app_id=f"exec:{resolved}",
        )

    icon = "text-x-generic"
    if HAS_GI:
        guessed = Gio.content_type_guess(str(target), None)[0]
        icon_names = Gio.content_type_get_icon(guessed)
        try:
            icon = icon_names.get_names()[0]
        except (AttributeError, IndexError, TypeError):
            pass
    return add_from_command(
        target.name,
        f"xdg-open {shell_quote(resolved)}",
        icon=icon,
        app_id=f"file:{resolved}",
    )


def add_appinfo(app) -> tuple[Path, bool]:
    desktop_app = Gio.DesktopAppInfo.new(app.get_id()) if app.get_id() else None
    filename = desktop_app.get_filename() if desktop_app else None
    if filename and Path(filename).exists():
        return add_from_desktop_file(Path(filename), app_id=app.get_id())
    icon = None
    gicon = app.get_icon()
    if HAS_GI and isinstance(gicon, Gio.ThemedIcon) and gicon.get_names():
        icon = gicon.get_names()[0]
    elif gicon:
        icon = gicon.to_string()
    return add_from_command(
        app.get_display_name() or app.get_name() or "Application",
        app.get_commandline() or "",
        icon=icon,
        app_id=app.get_id(),
    )


def remove_launcher(path: Path) -> None:
    path = Path(path).expanduser()
    if path.exists():
        path.unlink()


def listed_apps() -> list:
    if not HAS_GI:
        return []
    apps = [
        app
        for app in Gio.AppInfo.get_all()
        if app.should_show() and app.get_id() and app.get_commandline()
    ]
    apps.sort(key=lambda a: (a.get_display_name() or a.get_name() or "").casefold())
    return apps


def launcher_for_app(app) -> Path | None:
    command = app.get_commandline() or ""
    return existing_launcher_for(
        app_id=app.get_id(),
        exec_line=command,
        name=app.get_display_name() or app.get_name(),
    )


def selected_paths(argv: list[str]) -> list[Path]:
    for key in (
        "NAUTILUS_SCRIPT_SELECTED_FILE_PATHS",
        "NEMO_SCRIPT_SELECTED_FILE_PATHS",
        "CAJA_SCRIPT_SELECTED_FILE_PATHS",
    ):
        env = os.environ.get(key, "").strip()
        if env:
            return [Path(p) for p in env.splitlines() if p.strip()]

    for key in (
        "NAUTILUS_SCRIPT_SELECTED_URIS",
        "NEMO_SCRIPT_SELECTED_URIS",
        "CAJA_SCRIPT_SELECTED_URIS",
    ):
        uris = os.environ.get(key, "").strip()
        if uris and HAS_GI:
            paths = []
            for uri in uris.splitlines():
                local = Gio.File.new_for_uri(uri.strip()).get_path()
                if local:
                    paths.append(Path(local))
            if paths:
                return paths

    return [Path(a) for a in argv if a and not a.startswith("-")]


def manager_path() -> Path:
    return Path(__file__).resolve().parent / "manager.py"


def _print_result(path: Path, created: bool) -> None:
    status = "created" if created else "already on desktop"
    print(f"{status}: {path}")


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        description="Add application launchers to the Linux desktop"
    )
    parser.add_argument("paths", nargs="*", help="Files, folders, or .desktop files")
    parser.add_argument("--from-filemanager", "--from-nautilus", action="store_true")
    parser.add_argument("--app-id", help="Installed application id, e.g. firefox.desktop")
    parser.add_argument("--name")
    parser.add_argument("--exec", dest="command")
    parser.add_argument("--icon")
    parser.add_argument("--working-directory")
    parser.add_argument("--terminal", action="store_true")
    parser.add_argument("--remove", metavar="DESKTOP_FILE")
    parser.add_argument("--gui", action="store_true")
    parser.add_argument("--version", action="store_true")
    args = parser.parse_args(argv)

    if args.version:
        print(VERSION)
        return 0

    if args.gui:
        os.execv(sys.executable, [sys.executable, str(manager_path())])

    if args.remove:
        remove_launcher(Path(args.remove))
        return 0

    if not HAS_GI:
        print(
            "error: python3-gi (PyGObject) is required. See README.md.",
            file=sys.stderr,
        )
        return 1

    try:
        if args.app_id:
            app = Gio.DesktopAppInfo.new(args.app_id)
            if app is None:
                raise FileNotFoundError(args.app_id)
            path, created = add_appinfo(app)
            _print_result(path, created)
            notify("Add to Desktop", f"{'Added' if created else 'Already present'}: {path.stem}")
            return 0

        if args.name and args.command:
            path, created = add_from_command(
                args.name,
                args.command,
                icon=args.icon,
                working_directory=args.working_directory,
                terminal=args.terminal,
            )
            _print_result(path, created)
            notify("Add to Desktop", f"{'Added' if created else 'Already present'}: {path.stem}")
            return 0

        paths = selected_paths(args.paths) if args.from_filemanager else [Path(p) for p in args.paths]
        if not paths:
            if args.from_filemanager:
                os.execv(sys.executable, [sys.executable, str(manager_path())])
            parser.print_help()
            return 2

        added = []
        for item in paths:
            path, created = add_path(Path(item))
            _print_result(path, created)
            added.append(path.stem)
        if args.from_filemanager:
            notify("Add to Desktop", ", ".join(added))
        return 0
    except Exception as exc:  # noqa: BLE001
        print(f"error: {exc}", file=sys.stderr)
        if args.from_filemanager:
            notify("Add to Desktop failed", str(exc))
        return 1


if __name__ == "__main__":
    sys.exit(main())
