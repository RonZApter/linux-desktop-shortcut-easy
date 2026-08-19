#!/usr/bin/env bash
# Install Desktop Shortcut Manager for the current user on any Linux desktop.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
BIN_DIR="${XDG_BIN_HOME:-$HOME/.local/bin}"
APP_DIR="$DATA_HOME/desktop-shortcut-manager"

die() { echo "error: $*" >&2; exit 1; }

command -v python3 >/dev/null || die "python3 is required"

if ! python3 -c "import gi; gi.require_version('Gio','2.0'); gi.require_version('Gtk','3.0')" 2>/dev/null; then
  cat >&2 <<'EOF'
Missing Python GObject / GTK 3 bindings. Install them with your package manager, then re-run ./install.sh:

  Debian / Ubuntu / Mint:  sudo apt install python3-gi python3-gi-cairo gir1.2-gtk-3.0 gir1.2-glib-2.0
  Fedora / RHEL:           sudo dnf install python3-gobject gtk3
  Arch / Manjaro:          sudo pacman -S python-gobject gtk3
  openSUSE:                sudo zypper install python3-gobject typelib-1_0-Gtk-3_0
EOF
  exit 1
fi

mkdir -p "$APP_DIR" "$BIN_DIR" "$DATA_HOME/applications"

install -m 0755 "$ROOT/dsm.py" "$APP_DIR/dsm.py"
install -m 0755 "$ROOT/manager.py" "$APP_DIR/manager.py"
install -m 0644 "$ROOT/meta.py" "$APP_DIR/meta.py"
install -m 0755 "$ROOT/uninstall.sh" "$APP_DIR/uninstall.sh"

ICON_SRC="$ROOT/data/icons/io.github.ronzapter.DesktopShortcutManager.svg"
ICON_DIR="$DATA_HOME/icons/hicolor/scalable/apps"
mkdir -p "$ICON_DIR"
if [[ -f "$ICON_SRC" ]]; then
  install -m 0644 "$ICON_SRC" "$ICON_DIR/io.github.ronzapter.DesktopShortcutManager.svg"
fi

cat > "$BIN_DIR/add-to-desktop" <<EOF
#!/usr/bin/env bash
exec python3 "$APP_DIR/dsm.py" "\$@"
EOF

cat > "$BIN_DIR/desktop-shortcut-manager" <<EOF
#!/usr/bin/env bash
exec python3 "$APP_DIR/manager.py" "\$@"
EOF
chmod 0755 "$BIN_DIR/add-to-desktop" "$BIN_DIR/desktop-shortcut-manager"

DESKTOP_SRC="$ROOT/data/io.github.ronzapter.DesktopShortcutManager.desktop"
sed "s|^Exec=.*|Exec=$BIN_DIR/desktop-shortcut-manager|" "$DESKTOP_SRC" \
  > "$DATA_HOME/applications/io.github.ronzapter.DesktopShortcutManager.desktop"
cp "$DATA_HOME/applications/io.github.ronzapter.DesktopShortcutManager.desktop" \
  "$DATA_HOME/applications/desktop-shortcut-manager.desktop"
chmod 0644 "$DATA_HOME/applications/io.github.ronzapter.DesktopShortcutManager.desktop" \
  "$DATA_HOME/applications/desktop-shortcut-manager.desktop"

install_script() {
  local dest_dir="$1"
  mkdir -p "$dest_dir"
  cat > "$dest_dir/Add to Desktop" <<EOF
#!/usr/bin/env bash
export PATH="$BIN_DIR:\$PATH"
exec python3 "$APP_DIR/dsm.py" --from-filemanager "\$@"
EOF
  chmod 0755 "$dest_dir/Add to Desktop"
}

# GNOME Files, Nemo, Caja
install_script "$DATA_HOME/nautilus/scripts"
install_script "$DATA_HOME/nemo/scripts"
install_script "$CONFIG_HOME/caja/scripts"

# KDE Dolphin (Plasma 5 + 6)
for dolphin_dir in "$DATA_HOME/kio/servicemenus" "$DATA_HOME/kservices5/ServiceMenus"; do
  mkdir -p "$dolphin_dir"
  cat > "$dolphin_dir/add-to-desktop.desktop" <<EOF
[Desktop Entry]
Type=Service
ServiceTypes=KonqPopupMenu/Plugin
MimeType=all/all;
Actions=AddToDesktop;
X-KDE-Priority=TopLevel
X-KDE-StartupNotify=false

[Desktop Action AddToDesktop]
Name=Add to Desktop
Icon=user-desktop
Exec=$BIN_DIR/add-to-desktop --from-filemanager %F
EOF
done

# PCManFM / libfm
mkdir -p "$DATA_HOME/file-manager/actions"
cat > "$DATA_HOME/file-manager/actions/add-to-desktop.desktop" <<EOF
[Desktop Entry]
Type=Action
Name=Add to Desktop
Icon=user-desktop
Profiles=profile-zero;

[X-Action-Profile profile-zero]
Name=Add to Desktop
MimeTypes=all/all;
Exec=$BIN_DIR/add-to-desktop --from-filemanager %F
EOF

# Thunar custom action
python3 - "$CONFIG_HOME/Thunar/uca.xml" "$BIN_DIR/add-to-desktop" <<'PY'
import pathlib, sys, xml.etree.ElementTree as ET
path = pathlib.Path(sys.argv[1])
command = sys.argv[2] + " --from-filemanager %F"
unique = "dsm-add-to-desktop"
path.parent.mkdir(parents=True, exist_ok=True)
if path.exists():
    try:
        tree = ET.parse(path)
        root = tree.getroot()
    except ET.ParseError:
        root = ET.Element("actions")
        tree = ET.ElementTree(root)
else:
    root = ET.Element("actions")
    tree = ET.ElementTree(root)
if not any((el.text or "") == unique for el in root.findall("./action/unique-id")):
    action = ET.SubElement(root, "action")
    ET.SubElement(action, "icon").text = "user-desktop"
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

if command -v update-desktop-database >/dev/null; then
  update-desktop-database "$DATA_HOME/applications" >/dev/null 2>&1 || true
fi

echo "Installed for $USER"
echo "  GUI:     desktop-shortcut-manager"
echo "  CLI:     add-to-desktop"
echo "  Desktop: $(xdg-user-dir DESKTOP 2>/dev/null || echo "$HOME/Desktop")"
echo
echo "Right-click 'Add to Desktop' is available in Files/Nautilus, Nemo, Caja, Dolphin, Thunar and PCManFM (restart the file manager if the item does not appear yet)."
