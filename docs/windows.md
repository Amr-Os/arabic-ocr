# Windows

Native Windows is not supported. Use **WSL2** with a Linux distribution; the
tool then behaves like the Debian/Ubuntu instructions.

## WSL2 setup

In an elevated PowerShell:

```powershell
wsl --install -d Ubuntu
```

Open Ubuntu and install dependencies:

```bash
sudo apt update
sudo apt install python3 tesseract-ocr tesseract-ocr-ara \
    tesseract-ocr-eng poppler-utils xclip zenity git
git clone https://github.com/Amr-Os/arabic-ocr.git
cd arabic-ocr
./install.sh
ocr --fast /mnt/c/Users/you/Pictures/scan.jpg
```

Windows files are under `/mnt/c/...`. For speed and correct file watching,
keep working files inside the Linux home directory (`~/`).

## Clipboard

WSLg provides an X11 display, so `xclip` works and `ocr` copies to the Windows
clipboard. If `DISPLAY` is empty, update WSL:

```powershell
wsl --update
```

## GUI

The optional correction GUI needs a graphical session. With WSLg, install it
inside Ubuntu:

```bash
./install.sh --with-gui
ocr --correct ~/scan.pdf
```

If Qt cannot connect to the display, run it from an Ubuntu desktop session
instead, or use a Linux VM. The CLI is the reliable path on Windows.

## Native Windows

A native port would need a Windows build of `llama.cpp`, a Windows tesseract
installation, and a different clipboard/dialog layer. It is deliberately out
of scope for now.
