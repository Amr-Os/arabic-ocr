# Revised roadmap — X-AnyLabeling first, training later

Status: **Phases 0–3, 5 and distribution implemented** (install, line
detection, `ocr --correct`, dataset export, file-manager correction entry,
config, portable paths, Arch/Nix packaging). A real GUI correction + save was
completed and exported; the dataset re-export is byte-identical. Phase 4
(line-first `--engine ppocr`) is deliberately deferred — see below.
Owner: Amr. Product: `ocr` CLI + Nautilus integration.

## Why this revision

The earlier order was X-AnyLabeling → feedback memory (C) → tiny-model
training (A), but work drifted into PDF/tashkeel polish. Those are finished
and frozen. **No training work starts until X-AnyLabeling is integrated and
usable**, because the annotation/correction loop is what produces the training
data that phases C and A depend on.

## Goal

Make X-AnyLabeling (XAL) the product's human-in-the-loop layer:

1. **Correction GUI** — review and fix OCR output over the page image.
2. **Line detector** — PP-OCRv5 detection (ONNX, CPU) provides text-line boxes.
3. **Dataset builder** — every correction becomes a line crop + ground-truth
   transcription for later training and feedback memory.

Non-goals for this phase: model training, remote inference, CUDA, video,
annotation of anything other than text lines.

## Ground truth checked on 2026-11-30

| Item | Fact |
|---|---|
| Package | `x-anylabeling-cvhub==4.3.4`, Python ≥ 3.11 |
| Python available | 3.11.15 (venv + ensurepip OK) |
| Platform | Ubuntu, glibc 2.43, Wayland; `libxcb-cursor`, `libxkbcommon-x11` present |
| Core wheels | **462 MB measured** (PyQt6/Qt6/WebEngine, OpenCV, SciPy, onnxruntime, NumPy…) |
| OCR models | PP-OCRv5 det 4.55 MB + rec 15.76 MB + cls 0.57 MB = **20.9 MB** |
| Total download | **483 MB measured** (cap 700 MB, 69 %) |
| Installed size | **1.35 GB** venv + 21 MB models = **1.37 GB** on disk |
| Install time | 2026-11-30, ~11 min (`pip --no-cache-dir`) |
| Disk | 19 GB free (96 % used) — `pip --no-cache-dir`, no wheel cache kept |
| Arabic in PP-OCR | **Not supported** — rec covers Chinese/English/Japanese only |
| OCR annotation shape | `label: "text"`, `description: "<transcription>"`, polygon points |

Install method: **pip wheel into an isolated venv**, not the Linux bundle
(bundles are 430–670 MB and extract to > 1 GB) and not system Python 3.14.

## Architecture

```
ocr CLI (stdlib only)                XAL venv (Python 3.11, PyQt6)
  ├─ existing engines (Qwen/tesseract)
  ├─ ocr-lines  ── subprocess ──►  PP-OCRv5 det ONNX  (boxes, ~0.5 s/page)
  ├─ ocr-xal    ── subprocess ──►  X-AnyLabeling GUI  (correct, save JSON)
  └─ ocr-dataset ── reads JSON ──►  line crops + rec_gt.txt + labels.jsonl
```

- XAL runs as a **separate process**: GPL-3.0 does not affect the CLI, and the
  CLI keeps its stdlib-only promise.
- Everything is offline. The launcher passes `--no-auto-update-check`; model
  files are downloaded once, only on explicit approval.
- Storage: `~/.local/share/ocr/xal/{venv,models}` with `manifest.json`
  (version, size, checksum). Runtime logs stay in `~/.cache/ocr/`.
- Hard cap enforced by `ocr --xal-status`: download ≤ 700 MB, models ≤ 64 MB.

## Work plan

### Phase 0 — approval + staging — **done**
- Directory skeleton and size preflight (`ocr --xal-status`) created.
- User approved ≈ 483 MB; nothing else is fetched without asking.

### Phase 1 — install & launch — **done**
- Python 3.11.15 venv at `~/.local/share/ocr/xal/venv`.
- `pip install --no-cache-dir "x-anylabeling-cvhub[cpu]==4.3.4"` succeeded
  (462 MB wheels, 1.35 GB installed).
- `ocr-xal` launcher: pins `--work-dir`, `--no-auto-update-check`,
  `QT_QPA_PLATFORM=xcb` (Wayland offset).
- `ocr --xal-status` reports version, venv/data/model sizes, download budget,
  launcher state and cap check.
- PP-OCRv5 det/rec/cls pre-cached (20.9 MB) with `SHA256SUMS`; all three load
  in onnxruntime.
- Acceptance: GUI launches with xcb and offscreen; `version`/`checks` work.

### Phase 2 — correction loop — **done**
- `ocr-lines IMAGE` (venv Python, headless): PP-OCRv5 DB detection, polygon
  boxes, Arabic reading order (rows top→bottom, right→left); `--json`,
  `--crops DIR`, `--ltr`, `--limit`. ~0.5 s for an A4 page.
- `ocr --correct FILE...`:
  1. renders PDF pages (300 DPI) or symlinks images into a session workspace;
  2. detects line boxes and crops each line with padding;
  3. seeds each box's `description`:
     - VLM batched over line crops (6 per request) when a page has ≤ 120 lines;
     - per-crop tesseract `--psm 7` for denser pages or when the model is down;
     - a batch that returns the wrong line count is retried crop-by-crop;
     - `--no-seed` starts empty;
  4. writes an XAL pre-annotation JSON (`label: "text"`, `description`,
     rectangle points, `group_id`) and launches `ocr-xal` on the workspace;
  5. on save, lifts `description` back into text, rebuilding table rows from
     vertical overlap (cells joined by ` | `) and attaching a vertically
     centred day label to its nearest row;
  6. honours `--pages`, `--dpi`, `--tashkeel`, `-o`, `--split-pages`,
     `--no-clip`; prints/saves logical text and copies to the clipboard on a TTY;
  7. records `session.json` (`status`, `saved` pages, engine/dpi) so the
     dataset builder only accepts pages the user actually saved.
- Alignment decision: **VLM batches of line crops** (not whole-page text
  alignment, not tesseract TSV) — it survives the RTL scheduling table.
- Verified: `1.jpg` (13/13 lines correct, ~29 s seeding);
  a dense RTL schedule table, page 1 (67 cells, ~2 min seeding, every row
  coherent, correct room numbers); `-o` writes `1.txt`.
- Remaining acceptance: **passed** — three real sessions were saved in the GUI
  (a dense table page, an image, and a 3-page PDF); `ocr --export-dataset`
  produced 114 reviewed lines and a byte-identical rerun.

Gate G2 (closed 2026-11-30): a real correction round-trip is faster than
retyping, and only saved pages reached the dataset.

### Phase 3 — dataset builder — **done**
- `ocr-dataset export DIR` (venv helper, called by `ocr --export-dataset DIR`):
  - crops each corrected line with 20 % height padding, a 6 px white border and
    a 2× cubic upscale (no rotation loss);
  - writes `rec_gt.txt` (`path\ttext`), `labels.jsonl` (source, page, bbox,
    score, session, group_id, reviewed_at) and `dataset.json` (summary/stats);
  - dedupes identical crop+text by SHA-256, writes atomically (`os.replace`),
    prunes crops left over from a previous export;
  - full regeneration is deterministic — re-running is **byte-identical**.
- **Ground-truth gate:** `ocr --correct` records a `session.json`
  (`status: prepared` → `reviewed`, `saved` page list) by comparing each JSON
  with what it wrote before opening the GUI. Only pages the user actually
  saved (Ctrl+S) are exported; unreviewed seeds are skipped and counted.
  `--include-unreviewed` is an explicit testing escape hatch.
- Acceptance verified: table page → 66 lines (one empty line skipped), all
  crop paths valid; second run byte-identical; corrupt JSON warned + skipped;
  default export skipped 8 unreviewed sessions, a simulated saved session
  exported 13 lines.

### Phase 4 — line-first engine — **deferred (measured, no win)**
- Proposed `--engine ppocr`: PP-OCRv5 det + per-line recognition, rows rebuilt
  from boxes.
- Measurements: VLM transcription of line crops costs ~2 min for a 67-cell
  table (~30 s for 13 lines) versus ~25 s for one whole-page call, and the
  whole-page model already reproduces the table correctly.  Line-first adds
  no Arabic accuracy, so it stays out of the CLI hot path.
- Detection is still used by `ocr --correct` and the dataset builder.
- Revisit only if a layout benchmark shows a real gain (e.g. multi-column
  tables where whole-page order fails).

### Phase 5 — product integration — **done (real click pending)**
- `ocr-gui --correct` mode; Nautilus Scripts entry «OCR + تصحيح» runs it,
  keeps the quick «OCR» entry unchanged, copies the saved text and confirms.
- Config: `~/.config/ocr/config.json` (or `$XDG_CONFIG_HOME`) with `engine`,
  `lang`, `dpi`, `tashkeel`, `no_clip`; CLI flags override, `--clip` /
  `--no-tashkeel` undo boolean defaults, invalid config warns and falls back.
- Docs: README sections for correction, dataset export, config and file manager.
- Acceptance: wrapper dispatch verified for both modes with stub binaries;
  one real Nautilus click remains (needs the user's desktop session).

### Phase 5b — distribution — **done (published)**
- Published at <https://github.com/Amr-Os/arabic-ocr> with a CI smoke test and
  a Nix build check; `v0.1.0` was the first release, `v0.1.1` has packaging
  fixes.
- Portable paths: no hard-coded home/llama/model paths; `XDG_*` and `OCR_*`
  environment overrides, `llama_bin`/`model_root`/`xal_dir`/`port` config keys,
  per-engine `models` overrides. `llama-server`/`llama-mtmd-cli` are discovered
  on `PATH`; helpers are found next to the installed `ocr` or on `PATH`.
- `./install.sh` installs to `~/.local` (or `--prefix`), checks dependencies,
  installs desktop/Nautilus entries, and never downloads the GUI unless
  `--with-gui` is given. `./uninstall.sh [--purge]` reverses it.
- `ocr --install-gui` / `ocr-install-gui` replaces the manual install recipe:
  picks Python 3.11+ (or `uv`), creates the venv, pip-installs XAL, fetches
  the three PP-OCRv5 models, verifies SHA-256, and writes `manifest.json`.
- README is Arabic-first (`README.md`, RTL) with an English mirror
  (`README.en.md`) and a language switch at the top of both. Commands, paths,
  and inline code are marked LTR so they stay readable inside the RTL layout.
- `flake.nix` for NixOS/Nix (CLI wrapped with python/tesseract/poppler/
  clipboard/zenity/llama-cpp, plus dev shell); `packaging/aur/PKGBUILD` for
  Arch; docs for Arch, NixOS, WSL2/Windows, and models.
- Nautilus scripts now use absolute `ocr-gui` paths; `ocr-gui` finds its
  sibling `ocr`, supports Wayland/X11 clipboards, and honours `XDG_CACHE_HOME`.
- Acceptance: install into a throwaway prefix, run `--fast` and `--status`,
  verify absent-GUI messaging, stubbed file-manager dispatch, config parsing,
  and byte-identical dataset re-export. Real Nautilus click remains.

### Phase 6 — queued after XAL (not started)
- **C — feedback memory**: corrections become few-shot examples/glossary
  (cache-first, bounded, no training).
- **A — tiny model**: cascade tiny→VLM using the Phase 3 dataset. Requires
  Phase 3 sign-off and a separate download/training budget.

## Risks and mitigations

| Risk | Mitigation |
|---|---|
| Arabic PP-OCR rec unsupported | Use det only; Arabic stays on Qwen; English can use PP-OCR |
| Seeding boxes with the right line text (RTL tables) | Solved: batched VLM transcription of line crops; wrong-count batches retry per crop; table PDF is the gate |
| PyQt6/Qt6 on Wayland | `QT_QPA_PLATFORM=xcb`, system libs already present |
| Disk at 96 % | `--no-cache-dir`, cap checks, uninstall command |
| XAL schema/update drift | Pin 4.3.4; manifest records version; launcher blocks auto-update |
| GPL-3.0 | Separate process, no code linking; keep notice in README |
| XAL phones home (models/updates) | `--no-auto-update-check`, models pre-seeded, optional `unshare -n` run |

## Definition of done (this milestone)

- ✅ `ocr --correct` opens XAL with detected, seeded text lines; corrections
  are returned to the CLI (real sessions saved and exported).
- ✅ `ocr --export-dataset` produces a reproducible, byte-identical line-crop
  dataset, limited to pages the user saved in the GUI (114 lines from 3 real
  sessions).
- ✅ Total installed footprint known: 483 MB downloaded, 1.37 GB on disk,
  under the 700 MB download cap.
- ✅ Detector + correction GUI + dataset builder work end to end, including
  the Ctrl+S save gate.
- ✅ Nautilus «OCR + تصحيح» and config are wired and stub-tested; the real
  Nautilus click remains (the underlying `ocr --correct` was exercised).
- ✅ Portable installers and packages exist for generic Linux, Arch and Nix;
  the GUI is a separate opt-in download.
- ✅ No training code or model downloads were added.

## Download approval

Approved and executed on **2026-11-30**: 483 MB total (462 MB wheels + 21 MB
PP-OCRv5 models), 69 % of the 700 MB cap. No further downloads are made
without asking; the launcher runs with `--no-auto-update-check`.
