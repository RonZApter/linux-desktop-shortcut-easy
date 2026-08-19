Name:           desktop-shortcut-manager
Version:        1.0.1
Release:        1%{?dist}
Summary:        Create and manage Linux desktop shortcuts
License:        MIT
URL:            https://github.com/RonZApter/linux-desktop-shortcut-easy
Source0:        %{name}-%{version}.tar.gz
BuildArch:      noarch
BuildRequires:  python3-devel
Requires:       python3
Requires:       python3-gobject
Requires:       gtk3

%description
Desktop Shortcut Manager adds application icons to the desktop without
writing .desktop files by hand. Free, open source, no ads, no accounts.

%prep
%autosetup

%install
install -D -m 0644 dsm.py %{buildroot}%{_datadir}/%{name}/dsm.py
install -D -m 0644 manager.py %{buildroot}%{_datadir}/%{name}/manager.py
install -D -m 0644 meta.py %{buildroot}%{_datadir}/%{name}/meta.py
install -D -m 0644 data/io.github.ronzapter.DesktopShortcutManager.desktop \
  %{buildroot}%{_datadir}/applications/io.github.ronzapter.DesktopShortcutManager.desktop
install -D -m 0644 data/io.github.ronzapter.DesktopShortcutManager.metainfo.xml \
  %{buildroot}%{_datadir}/metainfo/io.github.ronzapter.DesktopShortcutManager.metainfo.xml
install -D -m 0644 data/icons/io.github.ronzapter.DesktopShortcutManager.svg \
  %{buildroot}%{_datadir}/icons/hicolor/scalable/apps/io.github.ronzapter.DesktopShortcutManager.svg
install -D -m 0755 packaging/rpm/desktop-shortcut-manager.sh %{buildroot}%{_bindir}/desktop-shortcut-manager
install -D -m 0755 packaging/rpm/add-to-desktop.sh %{buildroot}%{_bindir}/add-to-desktop

%files
%license LICENSE
%doc README.md
%{_bindir}/desktop-shortcut-manager
%{_bindir}/add-to-desktop
%{_datadir}/%{name}/
%{_datadir}/applications/io.github.ronzapter.DesktopShortcutManager.desktop
%{_datadir}/metainfo/io.github.ronzapter.DesktopShortcutManager.metainfo.xml
%{_datadir}/icons/hicolor/scalable/apps/io.github.ronzapter.DesktopShortcutManager.svg

%changelog
* Wed Aug 19 2026 Apter <https://github.com/RonZApter> - 1.0.1-1
- Install only one App Drawer launcher; remove the Accessories duplicate
* Wed Aug 19 2026 Apter <https://github.com/RonZApter> - 1.0.0-1
- Initial public package
