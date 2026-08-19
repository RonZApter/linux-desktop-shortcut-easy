# Desktop Shortcut Manager

A simple Linux utility that makes creating and managing desktop shortcuts easy.

**Free · Open source · Privacy friendly · Donations optional**

## Features

- Browse installed applications
- Add to Desktop / Remove from Desktop
- Create a custom shortcut (name, command, icon, working directory, run in terminal)
- Right-click **Scripts → Add to Desktop** in Files
- Finds your real desktop folder automatically

## Tested systems

- Ubuntu 24.04 LTS with GNOME

## Installation

### Option 1: Debian / Ubuntu package

Download the `.deb` from [Releases](https://github.com/RonZApter/linux-desktop-shortcut-easy/releases), then:

```bash
sudo apt install ./desktop-shortcut-manager_*_amd64.deb
```

### Option 2: Install from source

```bash
git clone https://github.com/RonZApter/linux-desktop-shortcut-easy.git
cd linux-desktop-shortcut-easy
./install.sh
```

This installs for your user only. Root is not required.

On Ubuntu, if the installer reports missing libraries:

```bash
sudo apt install python3-gi python3-gi-cairo gir1.2-gtk-3.0 gir1.2-glib-2.0
```

Then run `./install.sh` again.

After either method, open **Desktop Shortcut Manager** from the application menu, or run:

```bash
desktop-shortcut-manager
```

The App Drawer shows one entry: **Desktop Shortcut Manager**.

## Usage

1. Open **Desktop Shortcut Manager**.
2. Search for an app and click **Add to Desktop**.
3. Use **New shortcut** for a custom command.
4. Click **Remove from Desktop** to take a launcher off the desktop.

Existing desktop shortcuts are not deleted when you uninstall the app.

## Uninstall

Debian / Ubuntu package:

```bash
sudo apt remove desktop-shortcut-manager
```

Source install, from the cloned folder:

```bash
./uninstall.sh
```

## Report a bug

https://github.com/RonZApter/linux-desktop-shortcut-easy/issues

## Support / Donate

https://github.com/sponsors/RonZApter

Optional. No ads and no account required to use the app.

## License

[MIT](LICENSE) · Developed by **Apter**
