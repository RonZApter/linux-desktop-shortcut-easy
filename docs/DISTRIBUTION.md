# Distribution checklist

Do not spam. Create accounts only if you own them. Wait for a tagged GitHub release before public posts.

## GitHub

- [ ] Create public repository `RonZApter/desktop-shortcut-manager`
- [ ] Push `main`
- [ ] Enable GitHub Sponsors on `RonZApter` if you want donations
- [ ] Enable GitHub Pages from `/docs/pages` or the `docs/pages` folder on `main`
- [ ] Tag `v1.0.0-rc1` first, then `v1.0.0` after QA
- [ ] Publish the draft GitHub Release and attach DEB / AppImage / source / SHA256SUMS

## Packages

- [ ] DEB: attach `desktop-shortcut-manager_1.0.0_amd64.deb`
- [ ] AppImage: attach if `appimagetool` produced one; otherwise ship the AppDir runner and note host `python3-gi`
- [ ] Flatpak: test locally, then open a Flathub submission PR (may be delayed — this app writes host desktop files)
- [ ] RPM: build on Fedora/openSUSE when convenient; spec is in `packaging/rpm/`
- [ ] AUR: publish `packaging/aur/PKGBUILD` only after the GitHub tag exists and sha256 is filled in

## Discovery sites

Relevant, non-spam channels after a real release:

- Flathub (if accepted)
- [AlternativeTo](https://alternativeto.net/)
- [LinuxLinks](https://www.linuxlinks.com/) / distro software lists
- [Awesome Linux software](https://github.com/luong-komorebi/Awesome-Linux-Software) style lists (PR, do not spam)
- OMG! Ubuntu / It's FOSS — only if the story is genuinely useful
- [Product Hunt](https://www.producthunt.com/) — one launch post, after v1.0.0
- Reddit: r/linux, r/linux4noobs, r/Ubuntu, r/linuxapps — one honest post, no cross-spam
- GNOME / KDE discourse or Matrix only if the topic fits

## Copy

Use `docs/RELEASE_ANNOUNCEMENT.md`. Mention: free, open source, no ads, no registration, donations optional.
