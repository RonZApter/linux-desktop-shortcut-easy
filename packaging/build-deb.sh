#!/usr/bin/env bash
# Build a Debian package without rewriting the application.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=/dev/null
VERSION="$(python3 -c 'import sys; sys.path.insert(0, "'"$ROOT"'"); import meta; print(meta.VERSION)')"
APP_ID="io.github.ronzapter.DesktopShortcutManager"
PKG="desktop-shortcut-manager"
ARCH="${ARCH:-amd64}"
DIST="$ROOT/dist"
STAGE="$DIST/${PKG}_${VERSION}_${ARCH}"
rm -rf "$STAGE"
mkdir -p "$STAGE/DEBIAN" \
  "$STAGE/usr/bin" \
  "$STAGE/usr/share/$PKG" \
  "$STAGE/usr/share/applications" \
  "$STAGE/usr/share/metainfo" \
  "$STAGE/usr/share/icons/hicolor/scalable/apps" \
  "$STAGE/usr/share/doc/$PKG" \
  "$STAGE/usr/share/kio/servicemenus"

install -m 0644 "$ROOT/dsm.py" "$STAGE/usr/share/$PKG/dsm.py"
install -m 0644 "$ROOT/manager.py" "$STAGE/usr/share/$PKG/manager.py"
install -m 0644 "$ROOT/meta.py" "$STAGE/usr/share/$PKG/meta.py"
install -m 0644 "$ROOT/data/icons/$APP_ID.svg" "$STAGE/usr/share/icons/hicolor/scalable/apps/$APP_ID.svg"
install -m 0644 "$ROOT/data/$APP_ID.desktop" "$STAGE/usr/share/applications/$APP_ID.desktop"
install -m 0644 "$ROOT/data/$APP_ID.metainfo.xml" "$STAGE/usr/share/metainfo/$APP_ID.metainfo.xml"
install -m 0644 "$ROOT/LICENSE" "$STAGE/usr/share/doc/$PKG/copyright"
install -m 0644 "$ROOT/README.md" "$STAGE/usr/share/doc/$PKG/README.md"

cat > "$STAGE/usr/bin/desktop-shortcut-manager" <<'EOF'
#!/usr/bin/env python3
import os, sys
sys.path.insert(0, "/usr/share/desktop-shortcut-manager")
os.chdir("/usr/share/desktop-shortcut-manager")
from manager import main
raise SystemExit(main())
EOF

cat > "$STAGE/usr/bin/add-to-desktop" <<'EOF'
#!/usr/bin/env python3
import os, sys
sys.path.insert(0, "/usr/share/desktop-shortcut-manager")
os.chdir("/usr/share/desktop-shortcut-manager")
from dsm import main
raise SystemExit(main())
EOF
chmod 0755 "$STAGE/usr/bin/desktop-shortcut-manager" "$STAGE/usr/bin/add-to-desktop"

cat > "$STAGE/usr/share/kio/servicemenus/add-to-desktop.desktop" <<'EOF'
[Desktop Entry]
Type=Service
ServiceTypes=KonqPopupMenu/Plugin
MimeType=all/all;
Actions=AddToDesktop;
X-KDE-Priority=TopLevel

[Desktop Action AddToDesktop]
Name=Add to Desktop
Icon=io.github.ronzapter.DesktopShortcutManager
Exec=add-to-desktop --from-filemanager %F
EOF

cat > "$STAGE/DEBIAN/control" <<EOF
Package: $PKG
Version: $VERSION
Section: utils
Priority: optional
Architecture: $ARCH
Depends: python3 (>= 3.8), python3-gi, python3-gi-cairo, gir1.2-gtk-3.0, gir1.2-glib-2.0
Maintainer: Apter <https://github.com/RonZApter>
Homepage: https://github.com/RonZApter/linux-desktop-shortcut-easy
Description: Create and manage Linux desktop shortcuts
 Desktop Shortcut Manager adds application icons to the desktop without
 writing .desktop files by hand. It is free, open source and has no ads.
EOF

cat > "$STAGE/DEBIAN/postinst" <<'EOF'
#!/bin/sh
set -e
# Obsolete alias from 1.0.0 source/package installs; it appeared as Accessories.
rm -f /usr/share/applications/desktop-shortcut-manager.desktop
if command -v update-desktop-database >/dev/null; then
  update-desktop-database -q /usr/share/applications || true
fi
if command -v gtk-update-icon-cache >/dev/null; then
  gtk-update-icon-cache -q /usr/share/icons/hicolor || true
fi
exit 0
EOF
chmod 0755 "$STAGE/DEBIAN/postinst"

cat > "$STAGE/DEBIAN/postrm" <<'EOF'
#!/bin/sh
set -e
if command -v update-desktop-database >/dev/null; then
  update-desktop-database -q /usr/share/applications || true
fi
if command -v gtk-update-icon-cache >/dev/null; then
  gtk-update-icon-cache -q /usr/share/icons/hicolor || true
fi
exit 0
EOF
chmod 0755 "$STAGE/DEBIAN/postrm"

SIZE="$(du -sk "$STAGE" | awk '{print $1}')"
echo "Installed-Size: $SIZE" >> "$STAGE/DEBIAN/control"

dpkg-deb --build --root-owner-group "$STAGE" "$DIST/${PKG}_${VERSION}_${ARCH}.deb"
echo "Built $DIST/${PKG}_${VERSION}_${ARCH}.deb"
