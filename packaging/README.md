# Packaging

`PKGBUILD` builds the `kiri-shell` pacman package from the git tag `v$pkgver` on GitHub.
`scripts/package-layout` decides what goes where; [ADR 0008](../docs/adr/0008-packaging.md)
explains the split between the package (everything under `/usr`) and `kiri setup` (each
user's labwc config and app settings).

```sh
makepkg -f            # build
makepkg -si           # build and install (asks for sudo)
```

`kiri-shell.install` prints what to do after installing, upgrading and before removing.

## Releasing a version

1. Update `VERSION`, `pkgver` here and `CHANGELOG.md`, and commit.
2. Tag the commit `v<version>` and push the tag (the owner's step).
3. `makepkg -f` to check the build from the tag.

## Switching this machine from the per-user install to the package

The machine already has a hand-made `/usr/share/wayland-sessions/kiri.desktop`, identical to
the package's, so pacman needs to be told to take it over:

```sh
makepkg -f
sudo pacman -U --overwrite /usr/share/wayland-sessions/kiri.desktop kiri-shell-*.pkg.tar.zst
kiri setup     # removes the per-user copies of the shell, units and themes; keeps the settings record
```

Then log out of Kiri and back in. `scripts/uninstall` isn't needed first: `kiri setup` keeps
the same manifest and takes the per-user install's own files away.
