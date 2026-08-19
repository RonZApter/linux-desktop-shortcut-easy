#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DIST="$ROOT/dist"
mkdir -p "$DIST"
cd "$DIST"
shopt -s nullglob
artifacts=(*.deb *.AppImage *.rpm *.tar.gz *.zip)
if [[ ${#artifacts[@]} -eq 0 ]]; then
  echo "No artifacts in $DIST" >&2
  exit 1
fi
sha256sum -- "${artifacts[@]}" > SHA256SUMS
echo "Wrote $DIST/SHA256SUMS"
cat SHA256SUMS
