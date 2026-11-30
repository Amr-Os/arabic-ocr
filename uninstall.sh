#!/usr/bin/env bash
# uninstall.sh — remove ocr commands and desktop integration.
#
# User data (correction sessions, config, downloaded models) is kept unless
# --purge is given.

set -euo pipefail

PREFIX="${PREFIX:-$HOME/.local}"
ASSUME_YES=0
PURGE=0
DRY_RUN=0

say() { printf '%s\n' "$*"; }
die() { printf 'uninstall: %s\n' "$*" >&2; exit 1; }

usage() {
    cat <<'EOF'
Usage: ./uninstall.sh [options]

  --prefix DIR   install root used at install time (default: ~/.local)
  --purge        also delete ~/.cache/ocr, ~/.config/ocr and the XAL GUI
  -y, --yes      do not ask for confirmation
  --dry-run      print what would be removed
  -h, --help     show this help
EOF
}

while [ "$#" -gt 0 ]; do
    case "$1" in
        --prefix) [ "$#" -ge 2 ] || die "--prefix needs a directory"; PREFIX="$2"; shift ;;
        --purge) PURGE=1 ;;
        -y|--yes) ASSUME_YES=1 ;;
        --dry-run) DRY_RUN=1 ;;
        -h|--help) usage; exit 0 ;;
        *) die "unknown option: $1 (try --help)" ;;
    esac
    shift
done

PREFIX="${PREFIX/#\~/$HOME}"
BINDIR="$PREFIX/bin"
APPDIR="${XDG_DATA_HOME:-$HOME/.local/share}/applications"
NAUTILUSDIR="${XDG_DATA_HOME:-$HOME/.local/share}/nautilus/scripts"
DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/ocr"
CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}/ocr"
XAL="$DATA_HOME/ocr/xal"
MODELS="$DATA_HOME/ocr/models"
DOCDIR="$PREFIX/share/doc/ocr"

files=(
    "$BINDIR/ocr" "$BINDIR/ocr-gui" "$BINDIR/ocr-xal"
    "$BINDIR/ocr-lines" "$BINDIR/ocr-dataset" "$BINDIR/ocr-install-gui"
    "$APPDIR/ocr.desktop"
    "$NAUTILUSDIR/OCR" "$NAUTILUSDIR/OCR + تصحيح"
)

say "Will remove:"
for f in "${files[@]}"; do
    [ -e "$f" ] && say "  $f"
done

if [ "$PURGE" -eq 1 ]; then
    say "and user data / models:"
    for d in "$CACHE" "$CONFIG" "$XAL" "$MODELS" "$DOCDIR"; do
        [ -e "$d" ] && say "  $d"
    done
fi

if [ "$DRY_RUN" -eq 1 ]; then
    exit 0
fi

if [ "$ASSUME_YES" -ne 1 ]; then
    printf 'Continue? [y/N] '
    read -r answer || answer=""
    case "$answer" in
        y|Y|yes|YES) ;;
        *) say "cancelled"; exit 0 ;;
    esac
fi

for f in "${files[@]}"; do
    rm -f "$f"
done

if [ "$PURGE" -eq 1 ]; then
    rm -rf "$CACHE" "$CONFIG" "$XAL" "$MODELS" "$DOCDIR"
    rmdir "$DATA_HOME/ocr" 2>/dev/null || true
fi

say "Removed."
