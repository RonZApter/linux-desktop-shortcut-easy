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
rm -f "$DATA_HOME/icons/hicolor/scalable/apps/$APP_ID.svg"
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
if command -v gtk-update-icon-cache >/dev/null && [[ -d "$DATA_HOME/icons/hicolor" ]]; then
  gtk-update-icon-cache -f "$DATA_HOME/icons/hicolor" >/dev/null 2>&1 || true
fi

echo "Desktop Shortcut Manager was removed."
echo "Shortcuts already on your desktop were not deleted."
