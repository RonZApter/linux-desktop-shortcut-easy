# Desktop Shortcut Manager

A simple Linux utility that makes creating and managing desktop shortcuts easy.

Browse installed applications, click **Add to Desktop**, or create a custom launcher. No `.desktop` files to write by hand, no account, no ads.

**Free · Open source · Privacy friendly · Donations optional**

## Features

- Add a launcher for any installed application
- Remove a launcher from the desktop
- Create a custom shortcut (name, command, icon, working directory, run in terminal)
- Right-click **Add to Desktop** in common file managers
- Detects the real desktop folder with `xdg-user-dir DESKTOP`
- On GNOME-family sessions, marks launchers as trusted so the Untrusted dialog does not appear

## Tested

- Ubuntu 24.04 LTS, GNOME 46, Wayland

## Expected to work

Distributions: Debian, Linux Mint, Pop!_OS, Fedora, Arch Linux and other FreeDesktop systems with Python 3 and GTK 3.

Desktop environments: GNOME, KDE Plasma, Cinnamon, XFCE (and other sessions that honour XDG desktop directories and `.desktop` launchers).

File managers: Files/Nautilus, Nemo, Caja, Dolphin, Thunar, PCManFM.

## Requirements

- Linux
- Python 3.8+
- PyGObject and GTK 3 (`python3-gi`, `gir1.2-gtk-3.0`)

```bash
# Debian / Ubuntu / Linux Mint / Pop!_OS
sudo apt install python3-gi python3-gi-cairo gir1.2-gtk-3.0 gir1.2-glib-2.0

# Fedora
sudo dnf install python3-gobject gtk3

# Arch
sudo pacman -S python-gobject gtk3
```

## Installation

### From source (any distro, current user, no root)

```bash
git clone https://github.com/RonZApter/desktop-shortcut-manager.git
cd desktop-shortcut-manager
./install.sh
```

### DEB (Ubuntu, Debian, Linux Mint, Pop!_OS)

```bash
sudo apt install ./desktop-shortcut-manager_1.0.0_amd64.deb
```

Build it yourself:

```bash
./packaging/build-deb.sh
```

Uninstall: `sudo apt remove desktop-shortcut-manager`

GNOME Files context-menu scripts live in the user profile. After a DEB install, run `./install.sh` once as your user if you want **Scripts → Add to Desktop**. Dolphin system-wide service menus are included in the package.

### AppImage

```bash
chmod +x Desktop_Shortcut_Manager-1.0.0-x86_64.AppImage
./Desktop_Shortcut_Manager-1.0.0-x86_64.AppImage
```

This AppImage bundles the application. It still expects host GTK 3 / PyGObject. If those packages are missing, the runner prints the install command.

Build:

```bash
./packaging/build-appimage.sh
```

### Flatpak

A Flatpak manifest is in `packaging/flatpak/`. It is prepared for a future Flathub submission. The sandbox can write the XDG desktop folder, but host file-manager plugins are limited inside Flatpak. See [docs/DISTRIBUTION.md](docs/DISTRIBUTION.md).

```bash
flatpak-builder --user --install build-dir packaging/flatpak/io.github.ronzapter.DesktopShortcutManager.yml
```

### RPM / AUR

- Fedora / RHEL-compatible: `packaging/rpm/desktop-shortcut-manager.spec` (not built in this Ubuntu QA environment)
- Arch: `packaging/aur/PKGBUILD` — do not publish to AUR until a GitHub tag and checksum exist

## Usage

Open **Desktop Shortcut Manager** from the app menu, or run:

```bash
desktop-shortcut-manager
```

- Search an app → **Add to Desktop** or **Remove from Desktop**
- **New shortcut** for a custom command
- Menu → **About**, **Report a bug**, **Support this project**

File manager: right-click a `.desktop` file, executable or folder → **Add to Desktop** (under **Scripts** in GNOME Files).

CLI:

```bash
add-to-desktop --app-id org.gnome.Terminal.desktop
add-to-desktop --name "My tool" --exec /usr/local/bin/my-tool --icon utilities-terminal
add-to-desktop --remove "$(xdg-user-dir DESKTOP)/My tool.desktop"
```

## Known limitations

- GNOME still owns “trusted launcher” metadata; other desktops only need the executable bit.
- Flatpak cannot fully install Nautilus/Nemo user scripts inside the sandbox.
- The AppImage is not a fully self-contained GTK runtime.
- Flathub may treat host-desktop utilities strictly; submission is prepared but not guaranteed.

## Report a bug

https://github.com/RonZApter/desktop-shortcut-manager/issues

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md).

## Support / Donate

The app is free. There is no paywall and no donation popup on startup.

- GitHub Sponsors: https://github.com/sponsors/RonZApter  
  Enable Sponsors on the GitHub account if that page is not live yet.
- Ko-fi / Buy Me a Coffee: not configured (no invented URL)

## License

[MIT](LICENSE)

Developed by **Apter**.
