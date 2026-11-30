# Arabic OCR — local, private, Arabic-first

**English** | [العربية](README.md)

This is the English mirror of the primary Arabic README.

[![ci](https://github.com/Amr-Os/arabic-ocr/actions/workflows/ci.yml/badge.svg)](https://github.com/Amr-Os/arabic-ocr/actions/workflows/ci.yml)

A small Linux OCR tool that reads **Arabic first**, English second, and keeps
everything on your machine. It handles images and PDFs, reproduces tables,
runs from the terminal or the file manager, and can optionally open a
correction GUI where you fix the text and build a training dataset.

- **Local by default** — a vision model served by `llama.cpp`, with
  `tesseract` as an instant fallback. No cloud, no API keys, no telemetry.
- **Arabic-aware** — Arabic diacritics are stripped by default (`--tashkeel`
  keeps them), Arabic letters are validated, and terminal output can be
  reordered for LTR terminals without changing the saved text.
- **PDF-native** — pages are rendered at 300 DPI, with page markers, page
  ranges, split output, and an optional embedded-text fast path.
- **Tables** — rows are reproduced one per line with `" | "` column
  separators, so a schedule or invoice stays readable.
- **Optional correction loop** — X-AnyLabeling opens with detected line boxes
  and seeded text; what you save becomes ground truth for a line-level OCR
  dataset.

> The GUI is **not** installed by default. `ocr` is a small Python script and
> works immediately with tesseract. Adding the GUI downloads about **483 MB**
> (X-AnyLabeling + PP-OCRv5 line models) into an isolated venv.

## Quick start

### Arch Linux

```bash
sudo pacman -S --needed git python tesseract tesseract-data-ara \
    tesseract-data-eng poppler wl-clipboard zenity
git clone https://github.com/Amr-Os/arabic-ocr.git
cd arabic-ocr
./install.sh                 # CLI + Nautilus entries (no GUI download)
ocr --fast image.jpg         # works immediately, tesseract only
```

See [docs/install-arch.md](docs/install-arch.md), including the AUR
`PKGBUILD` in `packaging/aur/`.

### NixOS / Nix

```bash
# Run without installing (tesseract path works with no model setup)
nix run github:Amr-Os/arabic-ocr -- --fast image.jpg

# Or install the CLI
nix profile install github:Amr-Os/arabic-ocr
```

See [docs/install-nixos.md](docs/install-nixos.md) for a
`configuration.nix` snippet, models, and the optional GUI.

### Debian / Ubuntu / other Linux

```bash
sudo apt install python3 tesseract-ocr tesseract-ocr-ara \
    tesseract-ocr-eng poppler-utils wl-clipboard zenity
git clone https://github.com/Amr-Os/arabic-ocr.git
cd arabic-ocr
./install.sh
```

`./install.sh --check` only checks dependencies and prints the right package
command for your distro. Nothing is downloaded unless you ask for it.

### Windows

Use **WSL2** (Ubuntu) and follow the Debian steps. Native Windows is not
supported; see [docs/windows.md](docs/windows.md).

## Add a stronger local model (recommended)

Out of the box `ocr` uses tesseract. For hard Arabic, tables, and small
digits, point it at a GGUF vision model running under `llama.cpp`:

```bash
# 1. Build/install llama.cpp with multimodal support so that
#    `llama-server` and `llama-mtmd-cli` are on PATH (or set llama_bin).
# 2. Put the model files under ~/.local/share/ocr/models (default), or
#    set "model_root" in ~/.config/ocr/config.json.
#
# 3. Check:
ocr --status
ocr image.jpg
```

Expected layout and model options: [docs/models.md](docs/models.md).
No model is required for `--fast`, and a failed model call automatically falls
back to tesseract unless you pass `--no-fallback`.

## Usage

```bash
ocr image.jpg                     # print text, copy to clipboard on a TTY
ocr scan.pdf                      # PDF, page by page (--- Page 3 --- markers)
ocr -o out/ scan.pdf              # write out/scan.txt
ocr -o out/ --split-pages scan.pdf # one txt per page
ocr --pages 2-7 scan.pdf          # only pages 2..7
ocr --text-layer scan.pdf         # use embedded text when present
ocr --fast scan.pdf               # tesseract only (instant)
ocr --tashkeel image.jpg          # keep Arabic diacritics
ocr --no-clip image.jpg           # do not touch the clipboard
ocr --raw image.jpg               # logical order, no terminal RTL shaping
```

Useful details:

- Interactive runs copy the result to the clipboard (`wl-copy`, `xclip`, or
  `xsel`). Pipes and `-o` files always keep logical order.
- Arabic is shown in visual order only on stdout for LTR terminals; the file,
  clipboard, and piped text stay in real logical order.
- PDF pages render at 300 DPI by default (`--dpi`); images keep tesseract's
  normal segmentation (`--psm` overrides).
- `--model qwen` (default) or `--model gemma`; `--keep` starts a resident
  model server for repeated use, `--off` stops it, `--status` checks it.

## File manager

After `./install.sh`:

- Nautilus: right-click an image/PDF → **Scripts → OCR** — extract and copy.
- Nautilus: right-click → **Scripts → OCR + تصحيح** — open the correction GUI,
  then copy the saved text.
- “Open With → OCR” is registered through `ocr.desktop`.

The wrapper is `ocr-gui`; errors from file-manager runs are logged to
`~/.cache/ocr/last-error.log`. `zenity` is used for dialogs and
`wl-clipboard`/`xclip` for the clipboard.

## Optional correction GUI

```bash
./install.sh --with-gui          # asks before the ~483 MB download
# or later:
ocr --install-gui
ocr --xal-status                 # footprint, model cache, caps
```

The GUI is [X-AnyLabeling](https://github.com/CVHub520/X-AnyLabeling), kept in
its own Python venv under `~/.local/share/ocr/xal`; the OCR CLI never imports
PyQt. It needs Python 3.11+ (the installer can use `uv` to fetch 3.11 if the
system one is too old or its wheels do not fit).

Correction workflow:

```bash
ocr --correct scan.pdf
```

1. Pages are rendered, lines detected (~0.5 s/page), and boxes seeded with
   OCR text (vision model for sparse pages, tesseract for dense tables).
2. X-AnyLabeling opens. Select a box, edit its **description**, press
   **Ctrl+S**, then close the window. Use `D`/`A` for next/previous page.
3. Only pages actually saved with **Ctrl+S** become training data. Saved text
   is printed, optionally written with `-o`, and copied to the clipboard.

Build a line dataset from reviewed pages:

```bash
ocr --export-dataset ~/datasets/arabic-lines
# crops/, rec_gt.txt, labels.jsonl, dataset.json
```

Crops are padded, get a white border, and are upscaled 2×. Reruns are
deterministic and byte-identical; unreviewed sessions are skipped. Use
`--include-unreviewed` only for testing — it exports raw OCR seeds.

## Configuration

Optional `~/.config/ocr/config.json` (or `$XDG_CONFIG_HOME/ocr/config.json`):

```json
{
  "engine": "qwen",
  "lang": "ara+eng",
  "dpi": 300,
  "tashkeel": false,
  "no_clip": false,
  "llama_bin": "/path/to/llama.cpp/build/bin",
  "model_root": "/path/to/models",
  "xal_dir": "/path/to/xal",
  "port": 18931
}
```

All keys are optional. Command-line flags win; `--no-tashkeel` and `--clip`
undo the boolean defaults. Invalid JSON or an unknown engine prints a warning
and falls back to built-in defaults — a broken config never stops OCR.

Environment overrides: `OCR_LLAMA_BIN`, `OCR_MODEL_ROOT`, `OCR_XAL_DIR`,
`OCR_PORT`, `XDG_CONFIG_HOME`, `XDG_DATA_HOME`, `XDG_CACHE_HOME`.

## What gets stored

| Path | Contents |
| --- | --- |
| `~/.local/bin/ocr*` | commands (`ocr`, `ocr-gui`, `ocr-xal`, helpers) |
| `~/.cache/ocr/` | resident-server pid/log, correction sessions, last GUI error |
| `~/.config/ocr/config.json` | optional settings |
| `~/.local/share/ocr/models/` | optional GGUF vision models |
| `~/.local/share/ocr/xal/` | optional GUI venv + PP-OCRv5 models |

Correction sessions are ordinary folders with the rendered page, the
X-AnyLabeling JSON, and `session.json`; delete them whenever you like.

## Performance (reference machine, 8 GB VRAM)

| Workload | Time |
| --- | --- |
| tesseract, one image/PDF page | < 1 s |
| PP-OCRv5 line detection, A4 at 300 DPI | ~0.5 s |
| Qwen3.5-9B whole page, 13 lines | ~30 s |
| Qwen3.5-9B whole page, 67-cell table | ~25 s |
| Correction seeding, 67-cell table | ~2 min |

Whole-page transcription is usually faster than per-line recognition, so the
CLI does not run a separate recognition pass over every detected line. Line
detection is used by the correction session and the dataset builder.

## Troubleshooting

- **`ocr --status` says “not running”** — normal. Start with `ocr --keep` or
  just run `ocr image.jpg`; a temporary server is started as needed.
- **`llama-server not found`** — install `llama.cpp` or set `llama_bin`; or
  use `ocr --fast`.
- **`tesseract is not installed`** — install `tesseract` plus the `ara` and
  `eng` traineddata.
- **No clipboard** — install `wl-clipboard` (Wayland) or `xclip` (X11).
- **No GUI window** — run `ocr --correct` from a desktop terminal, not SSH;
  `DISPLAY` or `WAYLAND_DISPLAY` must be set. Check `ocr --xal-status`.
- **Arabic looks reversed in the terminal** — that is the LTR visual-order
  display. Use `--raw`, redirect to a file, or paste from the clipboard.
- **PDF error about a password** — encrypted PDFs are not supported; decrypt
  them first.

## Uninstall

```bash
./uninstall.sh              # remove commands and desktop entries
./uninstall.sh --purge      # also remove sessions, config, models, GUI
```

## License

The OCR tool is MIT licensed. The optional GUI is X-AnyLabeling (GPL-3.0),
installed separately as a distinct process and never linked into the CLI.

This project was built for Arabic documents; contributions and test pages in
other RTL scripts are welcome.
