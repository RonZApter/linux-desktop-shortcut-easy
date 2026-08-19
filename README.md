# Desktop Shortcut Manager

Add application icons to the Linux desktop without writing `.desktop` files by hand.

Works as a per-user tool on GNOME, KDE Plasma, Cinnamon, MATE, XFCE, LXDE/LXQt and other desktops that follow the [Desktop Entry](https://specifications.freedesktop.org/desktop-entry-spec/) and [XDG user dirs](https://www.freedesktop.org/wiki/Software/xdg-user-dirs/) specifications.

## Features

- **Add to Desktop** from the file manager context menu
- **Desktop Shortcut Manager** window listing installed apps with Add / Remove
- Custom shortcut dialog: name, command, icon, working directory, run in terminal
- Detects the real desktop folder with `xdg-user-dir DESKTOP`
- Marks launchers executable and trusted on GNOME (no Untrusted Launcher dialog)

## Requirements

- Linux
- Python 3.8+
- PyGObject and GTK 3

Install the bindings with your distro packages (not pip):

```bash
# Debian / Ubuntu / Linux Mint
sudo apt install python3-gi python3-gi-cairo gir1.2-gtk-3.0 gir1.2-glib-2.0

# Fedora
sudo dnf install python3-gobject gtk3

# Arch / Manjaro
sudo pacman -S python-gobject gtk3

# openSUSE
sudo zypper install python3-gobject typelib-1_0-Gtk-3_0
```

## Install

```bash
chmod +x install.sh uninstall.sh
./install.sh
```

Files are installed only for the current user (`~/.local`). Root is not required.

## Usage

### File manager

Right-click a `.desktop` file, executable, or folder:

- **GNOME Files / Nautilus:** Scripts → Add to Desktop
- **Nemo / Caja:** Scripts → Add to Desktop
- **Dolphin:** Add to Desktop
- **Thunar / PCManFM:** Add to Desktop

Restart the file manager once if the menu item does not appear immediately.

### Application window

Open **Desktop Shortcut Manager** from the app menu, or run:

```bash
desktop-shortcut-manager
```

Search an app and click **Add to Desktop** or **Remove from Desktop**.  
**New shortcut** creates a custom launcher.

### Command line

```bash
add-to-desktop --app-id org.gnome.Terminal.desktop
add-to-desktop /usr/share/applications/firefox.desktop
add-to-desktop --name "My tool" --exec /usr/local/bin/my-tool --icon utilities-terminal
add-to-desktop --remove "$(xdg-user-dir DESKTOP)/My tool.desktop"
```

## Uninstall

```bash
./uninstall.sh
# or
~/.local/share/desktop-shortcut-manager/uninstall.sh
```

Icons already on the desktop are not deleted.

## License

MIT

---

## עברית

כלי קטן להוספת אייקונים לשולחן העבודה בלינוקס.

```bash
./install.sh
```

אחרי ההתקנה:

1. קליק ימני בסייר הקבצים → **Add to Desktop**
2. או פתיחת **Desktop Shortcut Manager** → בחירת אפליקציה → **Add to Desktop**
3. **New shortcut** ליצירת קיצור מותאם אישית
