#!/usr/bin/env bash
# install.sh — install ocr into ~/.local (no root needed).
#
#   ./install.sh                    # command line + file-manager entries
#   ./install.sh --with-gui         # also download X-AnyLabeling (~483 MB)
#   ./install.sh --prefix DIR       # install somewhere else
#   ./install.sh --check            # only check system dependencies

set -euo pipefail

REPO_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
PREFIX="${PREFIX:-$HOME/.local}"
BINDIR="$PREFIX/bin"
APPDIR="${XDG_DATA_HOME:-$HOME/.local/share}/applications"
NAUTILUSDIR="${XDG_DATA_HOME:-$HOME/.local/share}/nautilus/scripts"
DOCDIR="$PREFIX/share/doc/ocr"

WITH_GUI=0
INSTALL_NAUTILUS=1
INSTALL_DESKTOP=1
ASSUME_YES=0
CHECK_ONLY=0
IGNORE_MISSING=0

say() { printf '%s\n' "$*"; }
warn() { printf 'warning: %s\n' "$*" >&2; }
die() { printf 'install: %s\n' "$*" >&2; exit 1; }

usage() {
    cat <<'EOF'
Install the ocr command and optional file-manager integration.

Usage: ./install.sh [options]

  --prefix DIR       install root (default: ~/.local)
  --with-gui         also install X-AnyLabeling (~483 MB download, 1.4 GB disk)
  --no-nautilus      skip the Nautilus Scripts entries
  --no-desktop       skip the "Open With" .desktop entry
  -y, --yes          assume yes for prompts
  --check            check dependencies and print distro hints, install nothing
  --ignore-missing   install even when a runtime dependency is missing
  -h, --help         show this help

Nothing is downloaded unless --with-gui is given.  The GUI can also be added
later with: ocr --install-gui
EOF
}

while [ "$#" -gt 0 ]; do
    case "$1" in
        --prefix) [ "$#" -ge 2 ] || die "--prefix needs a directory"; PREFIX="$2"; shift ;;
        --with-gui) WITH_GUI=1 ;;
        --no-nautilus) INSTALL_NAUTILUS=0 ;;
        --no-desktop) INSTALL_DESKTOP=0 ;;
        -y|--yes) ASSUME_YES=1 ;;
        --check) CHECK_ONLY=1 ;;
        --ignore-missing) IGNORE_MISSING=1 ;;
        -h|--help) usage; exit 0 ;;
        *) die "unknown option: $1 (try --help)" ;;
    esac
    shift
done

PREFIX="${PREFIX/#\~/$HOME}"
BINDIR="$PREFIX/bin"
APPDIR="${XDG_DATA_HOME:-$HOME/.local/share}/applications"
NAUTILUSDIR="${XDG_DATA_HOME:-$HOME/.local/share}/nautilus/scripts"
DOCDIR="$PREFIX/share/doc/ocr"

# ---- dependency check -------------------------------------------------------
missing=()

need() {
    command -v "$1" >/dev/null 2>&1 || missing+=("$1")
}

need python3
need tesseract
command -v pdfinfo >/dev/null 2>&1 || missing+=("pdfinfo (poppler)")
command -v pdftoppm >/dev/null 2>&1 || missing+=("pdftoppm (poppler)")

if command -v tesseract >/dev/null 2>&1; then
    langs=$(tesseract --list-langs 2>/dev/null || true)
    case "$langs" in *ara*) ;; *) missing+=("tesseract language data: ara") ;; esac
    case "$langs" in *eng*) ;; *) missing+=("tesseract language data: eng") ;; esac
fi

command -v wl-copy >/dev/null 2>&1 || command -v xclip >/dev/null 2>&1 \
    || warn "no wl-copy/xclip: clipboard copying will be disabled"
command -v zenity >/dev/null 2>&1 \
    || warn "zenity not found: the Nautilus dialogs will not appear"
command -v llama-server >/dev/null 2>&1 \
    || warn "llama-server not found: OCR will use tesseract unless you set llama_bin"

if command -v python3 >/dev/null 2>&1; then
    python3 -c 'import sys; sys.exit(0 if sys.version_info >= (3,10) else 1)' \
        || missing+=("Python 3.10+ (found $(python3 -V 2>&1))")
fi

if [ "${#missing[@]}" -gt 0 ]; then
    say "Missing dependencies:"
    printf '  - %s\n' "${missing[@]}"
    say ""
    if [ -f /etc/os-release ]; then
        # shellcheck disable=SC1091
        . /etc/os-release
        case "${ID:-}${ID_LIKE:-}" in
            *arch*)
                say "Arch:   sudo pacman -S --needed python tesseract tesseract-data-ara \\"
                say "            tesseract-data-eng poppler wl-clipboard zenity"
                ;;
            *debian*|*ubuntu*)
                say "Debian/Ubuntu: sudo apt install python3 tesseract-ocr \\"
                say "            tesseract-ocr-ara tesseract-ocr-eng poppler-utils \\"
                say "            wl-clipboard zenity"
                ;;
            *nixos*)
                say "NixOS: add python3 tesseract poppler-utils wl-clipboard zenity"
                say "        to environment.systemPackages, or use: nix develop"
                ;;
        esac
    fi
    if [ "$IGNORE_MISSING" -ne 1 ]; then
        say ""
        say "Install them, then re-run this script (or use --ignore-missing)."
        exit 1
    fi
fi

if [ "$CHECK_ONLY" -eq 1 ]; then
    say "Dependency check finished."
    exit 0
fi

# ---- install the commands ---------------------------------------------------
install -d "$BINDIR" "$DOCDIR"
for f in ocr ocr-gui ocr-xal ocr-lines ocr-dataset ocr-install-gui; do
    install -m 755 "$REPO_DIR/bin/$f" "$BINDIR/$f"
done
say "installed commands in $BINDIR"

if [ -f "$REPO_DIR/config.example.json" ]; then
    install -m 644 "$REPO_DIR/config.example.json" "$DOCDIR/config.example.json"
fi
if [ -f "$REPO_DIR/README.md" ]; then
    install -m 644 "$REPO_DIR/README.md" "$DOCDIR/README.md"
fi
if [ -f "$REPO_DIR/README.en.md" ]; then
    install -m 644 "$REPO_DIR/README.en.md" "$DOCDIR/README.en.md"
fi

# ---- desktop entry ----------------------------------------------------------
if [ "$INSTALL_DESKTOP" -eq 1 ]; then
    install -d "$APPDIR"
    sed "s|@BINDIR@|$BINDIR|g" "$REPO_DIR/desktop/ocr.desktop.in" \
        > "$APPDIR/ocr.desktop"
    chmod 644 "$APPDIR/ocr.desktop"
    command -v update-desktop-database >/dev/null 2>&1 \
        && update-desktop-database "$APPDIR" >/dev/null 2>&1 || true
    say "installed Open With entry: $APPDIR/ocr.desktop"
fi

# ---- Nautilus scripts -------------------------------------------------------
if [ "$INSTALL_NAUTILUS" -eq 1 ]; then
    install -d "$NAUTILUSDIR"
    printf '#!/bin/sh\nexec "%s/ocr-gui" "$@"\n' "$BINDIR" \
        > "$NAUTILUSDIR/OCR"
    printf '#!/bin/sh\nexec "%s/ocr-gui" --correct "$@"\n' "$BINDIR" \
        > "$NAUTILUSDIR/OCR + تصحيح"
    chmod 755 "$NAUTILUSDIR/OCR" "$NAUTILUSDIR/OCR + تصحيح"
    say "installed Nautilus entries: OCR, OCR + تصحيح"
fi

# ---- optional GUI -----------------------------------------------------------
if [ "$WITH_GUI" -eq 1 ]; then
    say ""
    if [ "$ASSUME_YES" -eq 1 ]; then
        "$BINDIR/ocr-install-gui" --yes
    else
        "$BINDIR/ocr-install-gui"
    fi
else
    say ""
    say "The correction GUI is optional and was not downloaded."
    say "Add it later with:  ocr --install-gui"
fi

say ""
say "Done. Try:"
say "  ocr --fast IMAGE          # tesseract only, no model needed"
say "  ocr IMAGE                 # local vision model, tesseract fallback"
say "  ocr --xal-status          # optional GUI status"
say ""
say "Config (optional): ${XDG_CONFIG_HOME:-$HOME/.config}/ocr/config.json"
say "Docs: $DOCDIR/README.md"
