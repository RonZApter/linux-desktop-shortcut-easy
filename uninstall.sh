#!/usr/bin/env bash
# Remove Desktop Shortcut Manager files. Existing desktop icons are kept.
set -euo pipefail

DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
BIN_DIR="${XDG_BIN_HOME:-$HOME/.local/bin}"

rm -f "$BIN_DIR/add-to-desktop" "$BIN_DIR/desktop-shortcut-manager"
rm -f "$DATA_HOME/applications/desktop-shortcut-manager.desktop"
rm -f "$DATA_HOME/applications/io.github.ronzapter.DesktopShortcutManager.desktop"
rm -f "$DATA_HOME/icons/hicolor/scalable/apps/io.github.ronzapter.DesktopShortcutManager.svg"
rm -f "$DATA_HOME/nautilus/scripts/Add to Desktop"
rm -f "$DATA_HOME/nemo/scripts/Add to Desktop"
rm -f "$CONFIG_HOME/caja/scripts/Add to Desktop"
rm -f "$DATA_HOME/kio/servicemenus/add-to-desktop.desktop"
rm -f "$DATA_HOME/kservices5/ServiceMenus/add-to-desktop.desktop"
rm -f "$DATA_HOME/file-manager/actions/add-to-desktop.desktop"
rm -rf "$DATA_HOME/desktop-shortcut-manager"

python3 - "$CONFIG_HOME/Thunar/uca.xml" <<'PY' || true
import pathlib, sys, xml.etree.ElementTree as ET
path = pathlib.Path(sys.argv[1])
if not path.exists():
    raise SystemExit(0)
tree = ET.parse(path)
root = tree.getroot()
changed = False
for action in list(root.findall("action")):
    uid = action.findtext("unique-id")
    if uid == "dsm-add-to-desktop":
        root.remove(action)
        changed = True
if changed:
    tree.write(path, encoding="utf-8", xml_declaration=True)
PY

if command -v update-desktop-database >/dev/null; then
  update-desktop-database "$DATA_HOME/applications" >/dev/null 2>&1 || true
fi

echo "Desktop Shortcut Manager removed. Launchers already on the desktop were left in place."
