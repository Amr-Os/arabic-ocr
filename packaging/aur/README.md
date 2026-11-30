# Arch package

The `PKGBUILD` installs the CLI, helpers, desktop entry, and Nautilus scripts
system-wide.

```bash
git clone https://github.com/Amr-Os/arabic-ocr.git
cd arabic-ocr/packaging/aur
makepkg -si
```

`makepkg` builds from the GitHub `master` branch, so `pkgver()` produces a
`r<count>.<hash>` version until a release tag is present.

For an AUR submission, regenerate the metadata after each version bump:

```bash
makepkg --printsrcinfo > .SRCINFO
```

The optional correction GUI is not part of the package (it is a per-user,
~483 MB venv). Install it afterwards with:

```bash
ocr --install-gui
```
