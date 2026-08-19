#!/usr/bin/env bash
# Install Desktop Shortcut Manager for the current user (no root).
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
BIN_DIR="${XDG_BIN_HOME:-$HOME/.local/bin}"
APP_DIR="$DATA_HOME/desktop-shortcut-manager"
APP_ID="io.github.ronzapter.DesktopShortcutManager"
ICON_NAME="$APP_ID.svg"
DESKTOP_ID="$APP_ID.desktop"

die() {
  echo "error: $*" >&2
  exit 1
}

warn() {
  echo "warning: $*" >&2
}

require_file() {
  local path="$1"
  [[ -f "$path" ]] || die "missing required file: $path"
}

command -v python3 >/dev/null || die "python3 is required. Install it, then re-run ./install.sh."

if ! python3 -c "import gi; gi.require_version('Gio','2.0'); gi.require_version('Gtk','3.0')" 2>/dev/null; then
  cat >&2 <<'EOF'
error: Python GTK 3 bindings are missing.

On Ubuntu / Debian / Linux Mint / Pop!_OS:

  sudo apt install python3-gi python3-gi-cairo gir1.2-gtk-3.0 gir1.2-glib-2.0

Then re-run:

  ./install.sh
EOF
  exit 1
fi

require_file "$ROOT/dsm.py"
require_file "$ROOT/manager.py"
require_file "$ROOT/meta.py"
require_file "$ROOT/uninstall.sh"
require_file "$ROOT/data/icons/$ICON_NAME"
require_file "$ROOT/data/$DESKTOP_ID"

mkdir -p "$APP_DIR" "$BIN_DIR" "$DATA_HOME/applications" \
  "$DATA_HOME/icons/hicolor/scalable/apps"

install -m 0755 "$ROOT/dsm.py" "$APP_DIR/dsm.py"
install -m 0755 "$ROOT/manager.py" "$APP_DIR/manager.py"
install -m 0644 "$ROOT/meta.py" "$APP_DIR/meta.py"
install -m 0755 "$ROOT/uninstall.sh" "$APP_DIR/uninstall.sh"
install -m 0644 "$ROOT/data/icons/$ICON_NAME" "$DATA_HOME/icons/hicolor/scalable/apps/$ICON_NAME"

HICOLOR_INDEX="$DATA_HOME/icons/hicolor/index.theme"
if [[ ! -f "$HICOLOR_INDEX" ]]; then
  cat > "$HICOLOR_INDEX" <<'EOF'
[Icon Theme]
Name=Hicolor
Comment=Local fallback icon theme
Directories=scalable/apps

[scalable/apps]
Size=128
Context=Applications
Type=Scalable
MinSize=1
MaxSize=256
EOF
fi

# Quote paths so homes with spaces keep working.
python3 - "$BIN_DIR/add-to-desktop" "$APP_DIR/dsm.py" <<'PY'
import pathlib, sys
wrapper, target = sys.argv[1], sys.argv[2]
pathlib.Path(wrapper).write_text(
    "#!/usr/bin/env bash\n"
    f"exec python3 {target!r} \"$@\"\n",
    encoding="utf-8",
)
PY
python3 - "$BIN_DIR/desktop-shortcut-manager" "$APP_DIR/manager.py" <<'PY'
import pathlib, sys
wrapper, target = sys.argv[1], sys.argv[2]
pathlib.Path(wrapper).write_text(
    "#!/usr/bin/env bash\n"
    f"exec python3 {target!r} \"$@\"\n",
    encoding="utf-8",
)
PY
chmod 0755 "$BIN_DIR/add-to-desktop" "$BIN_DIR/desktop-shortcut-manager"

python3 - "$ROOT/data/$DESKTOP_ID" "$BIN_DIR/desktop-shortcut-manager" \
  "$DATA_HOME/applications/$DESKTOP_ID" \
  "$DATA_HOME/applications/desktop-shortcut-manager.desktop" <<'PY'
import pathlib, sys
src, exec_path, dest_id, dest_alias = sys.argv[1:5]
text = pathlib.Path(src).read_text(encoding="utf-8")
lines = []
for line in text.splitlines():
    if line.startswith("Exec="):
        lines.append(f"Exec={exec_path}")
    else:
        lines.append(line)
out = "\n".join(lines) + "\n"
pathlib.Path(dest_id).write_text(out, encoding="utf-8")
pathlib.Path(dest_alias).write_text(out, encoding="utf-8")
PY
chmod 0644 "$DATA_HOME/applications/$DESKTOP_ID" \
  "$DATA_HOME/applications/desktop-shortcut-manager.desktop"

install_script() {
  local dest_dir="$1"
  mkdir -p "$dest_dir"
  python3 - "$dest_dir/Add to Desktop" "$BIN_DIR" "$APP_DIR/dsm.py" <<'PY'
import pathlib, sys
wrapper, bindir, target = sys.argv[1:4]
content = (
    "#!/usr/bin/env bash\n"
    "export PATH=" + repr(bindir) + ':"$PATH"\n'
    "exec python3 " + repr(target) + ' --from-filemanager "$@"\n'
)
pathlib.Path(wrapper).write_text(content, encoding="utf-8")
PY
  chmod 0755 "$dest_dir/Add to Desktop"
}

install_script "$DATA_HOME/nautilus/scripts"
install_script "$DATA_HOME/nemo/scripts"
install_script "$CONFIG_HOME/caja/scripts"

write_dolphin_menu() {
  local dest="$1"
  mkdir -p "$(dirname "$dest")"
  python3 - "$dest" "$BIN_DIR/add-to-desktop" <<'PY'
import pathlib, sys
dest, exe = sys.argv[1], sys.argv[2]
pathlib.Path(dest).write_text(
    "[Desktop Entry]\n"
    "Type=Service\n"
    "ServiceTypes=KonqPopupMenu/Plugin\n"
    "MimeType=all/all;\n"
    "Actions=AddToDesktop;\n"
    "X-KDE-Priority=TopLevel\n"
    "X-KDE-StartupNotify=false\n"
    "\n"
    "[Desktop Action AddToDesktop]\n"
    "Name=Add to Desktop\n"
    "Icon=io.github.ronzapter.DesktopShortcutManager\n"
    f"Exec={exe} --from-filemanager %F\n",
    encoding="utf-8",
)
PY
}

write_dolphin_menu "$DATA_HOME/kio/servicemenus/add-to-desktop.desktop"
write_dolphin_menu "$DATA_HOME/kservices5/ServiceMenus/add-to-desktop.desktop"

mkdir -p "$DATA_HOME/file-manager/actions"
python3 - "$DATA_HOME/file-manager/actions/add-to-desktop.desktop" "$BIN_DIR/add-to-desktop" <<'PY'
import pathlib, sys
dest, exe = sys.argv[1], sys.argv[2]
pathlib.Path(dest).write_text(
    "[Desktop Entry]\n"
    "Type=Action\n"
    "Name=Add to Desktop\n"
    "Icon=io.github.ronzapter.DesktopShortcutManager\n"
    "Profiles=profile-zero;\n"
    "\n"
    "[X-Action-Profile profile-zero]\n"
    "Name=Add to Desktop\n"
    "MimeTypes=all/all;\n"
    f"Exec={exe} --from-filemanager %F\n",
    encoding="utf-8",
)
PY

# Only touch Thunar config if Thunar is present or already configured.
THUNAR_UCA="$CONFIG_HOME/Thunar/uca.xml"
if command -v thunar >/dev/null || [[ -f "$THUNAR_UCA" ]]; then
  python3 - "$THUNAR_UCA" "$BIN_DIR/add-to-desktop" <<'PY'
import pathlib, sys, xml.etree.ElementTree as ET
path = pathlib.Path(sys.argv[1])
command = sys.argv[2] + " --from-filemanager %F"
unique = "dsm-add-to-desktop"
path.parent.mkdir(parents=True, exist_ok=True)
if path.exists():
    try:
        tree = ET.parse(path)
        root = tree.getroot()
    except ET.ParseError as exc:
        raise SystemExit(f"error: cannot parse {path}: {exc}") from exc
else:
    root = ET.Element("actions")
    tree = ET.ElementTree(root)
if not any((el.text or "") == unique for el in root.findall("./action/unique-id")):
    action = ET.SubElement(root, "action")
    ET.SubElement(action, "icon").text = "io.github.ronzapter.DesktopShortcutManager"
    ET.SubElement(action, "name").text = "Add to Desktop"
    ET.SubElement(action, "unique-id").text = unique
    ET.SubElement(action, "command").text = command
    ET.SubElement(action, "description").text = "Create a launcher on the desktop"
    ET.SubElement(action, "patterns").text = "*"
    ET.SubElement(action, "directories")
    ET.SubElement(action, "audio-files")
    ET.SubElement(action, "image-files")
    ET.SubElement(action, "other-files")
    ET.SubElement(action, "text-files")
    ET.SubElement(action, "video-files")
    tree.write(path, encoding="utf-8", xml_declaration=True)
PY
fi

python3 -m py_compile "$APP_DIR/dsm.py" "$APP_DIR/manager.py" "$APP_DIR/meta.py" \
  || die "installed Python files failed to compile"

if command -v update-desktop-database >/dev/null; then
  if ! update-desktop-database "$DATA_HOME/applications" >/dev/null 2>&1; then
    warn "could not refresh the application menu database; log out and back in if the app is missing from the menu"
  fi
else
  warn "update-desktop-database is not installed; the app may appear in the menu after the next login"
fi

if command -v gtk-update-icon-cache >/dev/null && [[ -d "$DATA_HOME/icons/hicolor" ]]; then
  gtk-update-icon-cache -f "$DATA_HOME/icons/hicolor" >/dev/null 2>&1 || warn "could not refresh the icon cache"
fi

[[ -x "$BIN_DIR/desktop-shortcut-manager" ]] || die "wrapper was not installed: $BIN_DIR/desktop-shortcut-manager"
[[ -f "$DATA_HOME/applications/$DESKTOP_ID" ]] || die "application menu entry was not installed"

if [[ ":$PATH:" != *":$BIN_DIR:"* ]]; then
  warn "$BIN_DIR is not in PATH. Add this line to ~/.profile then open a new terminal:"
  echo "  export PATH=\"$BIN_DIR:\$PATH\"" >&2
fi

DESKTOP_DIR="$(xdg-user-dir DESKTOP 2>/dev/null || true)"
[[ -n "$DESKTOP_DIR" ]] || DESKTOP_DIR="$HOME/Desktop"

echo "Installed Desktop Shortcut Manager for $USER (user install, no root)."
echo "  Run:     desktop-shortcut-manager"
echo "  Menu:    Desktop Shortcut Manager"
echo "  Desktop: $DESKTOP_DIR"
echo
echo "If it does not appear in the application menu yet, log out and log back in."
echo "In Files, right-click a file then choose Scripts → Add to Desktop."
