#!/usr/bin/env bash
# Remove only files installed by Desktop Shortcut Manager.
# User-created desktop launchers are left in place.
set -euo pipefail

DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
BIN_DIR="${XDG_BIN_HOME:-$HOME/.local/bin}"
APP_ID="io.github.ronzapter.DesktopShortcutManager"

rm -f "$BIN_DIR/add-to-desktop" "$BIN_DIR/desktop-shortcut-manager"
rm -f "$DATA_HOME/applications/desktop-shortcut-manager.desktop"
rm -f "$DATA_HOME/applications/$APP_ID.desktop"

python3 - <<'PY' || true
"""Remove this app from GNOME app folders; drop an empty Accessories folder."""
import ast
import subprocess

REMOVE = {
    "desktop-shortcut-manager.desktop",
    "io.github.ronzapter.DesktopShortcutManager.desktop",
}

def gget(*args):
    try:
        return subprocess.check_output(["gsettings", "get", *args], text=True).strip()
    except (FileNotFoundError, subprocess.CalledProcessError):
        return None

def gset(*args):
    subprocess.run(["gsettings", "set", *args], check=False)

def parse_list(raw):
    if not raw:
        return []
    if raw.startswith("@as"):
        raw = raw[3:].strip()
    return list(ast.literal_eval(raw))

def folder_path(folder_id):
    return f"org.gnome.desktop.app-folders.folder:/org/gnome/desktop/app-folders/folders/{folder_id}/"

children_raw = gget("org.gnome.desktop.app-folders", "folder-children")
if children_raw is None:
    raise SystemExit(0)
children = parse_list(children_raw)
keep = []
for folder_id in children:
    key = folder_path(folder_id)
    apps_raw = gget(key, "apps")
    if apps_raw is None:
        keep.append(folder_id)
        continue
    apps = [a for a in parse_list(apps_raw) if a not in REMOVE]
    name_raw = gget(key, "name") or ""
    name = ast.literal_eval(name_raw) if name_raw.startswith("'") or name_raw.startswith('"') else name_raw.strip("'")
    if apps != parse_list(apps_raw):
        gset(key, "apps", str(apps))
    if not apps and name == "Accessories":
        continue
    keep.append(folder_id)
if keep != children:
    gset("org.gnome.desktop.app-folders", "folder-children", str(keep))
PY
rm -f "$DATA_HOME/icons/hicolor/scalable/apps/$APP_ID.svg"
rm -f "$DATA_HOME/icons/hicolor/48x48/apps/$APP_ID.png"
rm -f "$DATA_HOME/icons/hicolor/128x128/apps/$APP_ID.png"
rm -f "$DATA_HOME/icons/hicolor/256x256/apps/$APP_ID.png"
rm -f "$DATA_HOME/nautilus/scripts/Add to Desktop"
rm -f "$DATA_HOME/nemo/scripts/Add to Desktop"
rm -f "$CONFIG_HOME/caja/scripts/Add to Desktop"
rm -f "$DATA_HOME/kio/servicemenus/add-to-desktop.desktop"
rm -f "$DATA_HOME/kservices5/ServiceMenus/add-to-desktop.desktop"
rm -f "$DATA_HOME/file-manager/actions/add-to-desktop.desktop"
rm -rf "$DATA_HOME/desktop-shortcut-manager"

THUNAR_UCA="$CONFIG_HOME/Thunar/uca.xml"
if [[ -f "$THUNAR_UCA" ]]; then
  python3 - "$THUNAR_UCA" <<'PY'
import pathlib, sys, xml.etree.ElementTree as ET
path = pathlib.Path(sys.argv[1])
try:
    tree = ET.parse(path)
except ET.ParseError:
    raise SystemExit(0)
root = tree.getroot()
changed = False
for action in list(root.findall("action")):
    if action.findtext("unique-id") == "dsm-add-to-desktop":
        root.remove(action)
        changed = True
if changed:
    tree.write(path, encoding="utf-8", xml_declaration=True)
PY
fi

if command -v update-desktop-database >/dev/null; then
  update-desktop-database "$DATA_HOME/applications" >/dev/null 2>&1 || true
fi

echo "Desktop Shortcut Manager was removed."
echo "Shortcuts already on your desktop were not deleted."
