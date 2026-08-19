# Flathub submission notes

Manifest: `packaging/flatpak/io.github.ronzapter.DesktopShortcutManager.yml`

Application ID: `io.github.ronzapter.DesktopShortcutManager`

## What you must do

1. Push the public GitHub repository and tag `v1.0.0`.
2. Host screenshots at the URLs in the metainfo file (GitHub `raw.githubusercontent.com` after push).
3. Fork [flathub/flathub](https://github.com/flathub/flathub), add the manifest with a `git` source pointing at the tag, open a PR.
4. Expect extra review: this app writes host desktop launchers. Flathub may classify it as a host utility. If rejected, keep DEB / AppImage / source as the official packages.

## Permissions in the manifest

Only:

- display (X11/Wayland)
- `xdg-desktop` (write launchers)
- read-only application directories (to list installed apps)
- notifications

No full home access, no network for the app itself.
