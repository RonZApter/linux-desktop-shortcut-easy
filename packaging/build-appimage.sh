#!/usr/bin/env bash
# Produce a portable AppDir / AppImage that runs the existing GTK app.
# The AppImage still needs host Python GObject bindings (python3-gi + GTK 3).
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VERSION="$(python3 -c 'import sys; sys.path.insert(0, "'"$ROOT"'"); import meta; print(meta.VERSION)')"
APP_ID="io.github.ronzapter.DesktopShortcutManager"
DIST="$ROOT/dist"
APPDIR="$DIST/DesktopShortcutManager.AppDir"
rm -rf "$APPDIR"
mkdir -p "$APPDIR/usr/share/desktop-shortcut-manager" \
  "$APPDIR/usr/share/applications" \
  "$APPDIR/usr/share/icons/hicolor/scalable/apps" \
  "$APPDIR/usr/bin"

install -m 0644 "$ROOT/dsm.py" "$APPDIR/usr/share/desktop-shortcut-manager/dsm.py"
install -m 0644 "$ROOT/manager.py" "$APPDIR/usr/share/desktop-shortcut-manager/manager.py"
install -m 0644 "$ROOT/meta.py" "$APPDIR/usr/share/desktop-shortcut-manager/meta.py"
install -m 0644 "$ROOT/data/icons/$APP_ID.svg" "$APPDIR/usr/share/icons/hicolor/scalable/apps/$APP_ID.svg"
install -m 0644 "$ROOT/data/$APP_ID.desktop" "$APPDIR/usr/share/applications/$APP_ID.desktop"
ln -sf "usr/share/applications/$APP_ID.desktop" "$APPDIR/$APP_ID.desktop"
ln -sf "usr/share/icons/hicolor/scalable/apps/$APP_ID.svg" "$APPDIR/$APP_ID.svg"

cat > "$APPDIR/AppRun" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export PATH="$HERE/usr/bin:$PATH"
if ! python3 -c "import gi; gi.require_version('Gtk','3.0')" 2>/dev/null; then
  echo "This AppImage needs Python 3 GTK bindings on the host:" >&2
  echo "  Debian/Ubuntu: sudo apt install python3-gi gir1.2-gtk-3.0" >&2
  echo "  Fedora:        sudo dnf install python3-gobject gtk3" >&2
  echo "  Arch:          sudo pacman -S python-gobject gtk3" >&2
  exit 1
fi
export PYTHONPATH="$HERE/usr/share/desktop-shortcut-manager:${PYTHONPATH:-}"
cd "$HERE/usr/share/desktop-shortcut-manager"
if [[ "${1:-}" == "--cli" ]]; then
  shift
  exec python3 "$HERE/usr/share/desktop-shortcut-manager/dsm.py" "$@"
fi
exec python3 "$HERE/usr/share/desktop-shortcut-manager/manager.py" "$@"
EOF
chmod 0755 "$APPDIR/AppRun"

OUT="$DIST/Desktop_Shortcut_Manager-${VERSION}-x86_64.AppImage"
if [[ -x "$ROOT/packaging/appimagetool" ]]; then
  TOOL="$ROOT/packaging/appimagetool"
elif command -v appimagetool >/dev/null; then
  TOOL="$(command -v appimagetool)"
else
  echo "appimagetool not found; leaving AppDir at $APPDIR"
  echo "You can still run: $APPDIR/AppRun"
  exit 0
fi
ARCH=x86_64 "$TOOL" "$APPDIR" "$OUT"
chmod +x "$OUT"
echo "Built $OUT"
