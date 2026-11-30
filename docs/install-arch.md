# Arch Linux

## Packages

```bash
sudo pacman -S --needed \
    git python tesseract tesseract-data-ara tesseract-data-eng \
    poppler wl-clipboard zenity
```

- `poppler` provides `pdfinfo`/`pdftoppm` for PDFs.
- `wl-clipboard` is for Wayland; on X11 install `xclip` or `xsel` instead.
- `zenity` is only needed for the file-manager dialogs.
- For the vision model, install `llama.cpp` (repository or an AUR variant for
  your GPU) so `llama-server` is on `PATH`.

## Install

```bash
git clone https://github.com/Amr-Os/arabic-ocr.git
cd arabic-ocr
./install.sh
```

This copies the commands to `~/.local/bin`, the desktop entry to
`~/.local/share/applications`, and the Nautilus scripts to
`~/.local/share/nautilus/scripts`.

Add the optional GUI later:

```bash
./install.sh --with-gui       # asks before downloading ~483 MB
# or
ocr --install-gui
```

## AUR / makepkg

`packaging/aur/PKGBUILD` builds a system-wide package:

```bash
git clone https://github.com/Amr-Os/arabic-ocr.git
cd arabic-ocr/packaging/aur
makepkg -si
```

The package installs `/usr/bin/ocr`, the desktop entry, and Nautilus scripts.
The optional GUI is still per-user (`ocr --install-gui`) because it is a large
download into a private venv.

## Models

```bash
mkdir -p ~/.local/share/ocr/models
# put the GGUF + mmproj directories there, see docs/models.md
ocr --status
ocr image.jpg
```

Without a model, use `ocr --fast image.jpg`; it only needs tesseract.
