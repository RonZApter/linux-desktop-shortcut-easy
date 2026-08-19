#!/usr/bin/env bash
# Copy the app icon into a share prefix (…/icons/hicolor/…).
# Usage: install-hicolor-icons.sh /usr/share
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DEST="${1:?share directory, for example /usr/share}"
APP_ID="io.github.ronzapter.DesktopShortcutManager"
install -D -m 0644 "$ROOT/data/icons/$APP_ID.svg" \
  "$DEST/icons/hicolor/scalable/apps/$APP_ID.svg"
for size in 48 128 256; do
  install -D -m 0644 "$ROOT/data/icons/${size}x${size}.png" \
    "$DEST/icons/hicolor/${size}x${size}/apps/$APP_ID.png"
done
