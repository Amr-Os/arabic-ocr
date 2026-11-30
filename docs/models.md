# Local vision models

`ocr` can run entirely with tesseract (`--fast`). For hard Arabic, dense
tables, and small digits, use a GGUF vision model through `llama.cpp`.

No model is bundled. The commands below only **locate** local files; nothing
is downloaded by `ocr`.

## 1. llama.cpp with multimodal support

You need a build that provides both:

```bash
llama-server       # resident OpenAI-compatible server
llama-mtmd-cli     # one-shot multimodal CLI
```

Install options:

- **Arch:** install `llama.cpp` from the repositories (or an AUR variant
  matching your GPU), then check `command -v llama-server`.
- **NixOS:** the flake and `nix shell nixpkgs#llama-cpp` provide both.
- **Other:** build [llama.cpp](https://github.com/ggml-org/llama.cpp) with
  your backend (Vulkan, CUDA, ROCm, or CPU) and add `build/bin` to `PATH`.

If the binaries are not on `PATH`, point `ocr` at the directory:

```json
{
  "llama_bin": "/home/you/src/llama.cpp/build/bin"
}
```

or set `OCR_LLAMA_BIN` for one shell. A directory is expected to contain
`llama-server` and `llama-mtmd-cli`; a direct path to `llama-server` also
works (the CLI looks for `llama-mtmd-cli` next to it).

## 2. Model files

Default model root: `~/.local/share/ocr/models` (override with `model_root` or
`OCR_MODEL_ROOT`). The built-in names expect this layout:

```text
models/
├── Qwen3.5-9B-GGUF/
│   ├── Qwen3.5-9B-Q4_K_M.gguf
│   └── mmproj-Qwen3.5-9B-BF16.gguf
└── gemma-4-12B-it-QAT-GGUF/
    ├── gemma-4-12B-it-QAT-Q4_0.gguf
    └── mmproj-gemma-4-12B-it-QAT-BF16.gguf
```

Use a GGUF release that includes both the language model and the multimodal
projector (`mmproj`). Quantisation affects size and speed more than OCR
quality; Q4_K_M is the reference.

If your files live elsewhere or have different names, override each file:

```json
{
  "model_root": "/data/models",
  "models": {
    "qwen": {
      "model": "/data/models/my-qwen.gguf",
      "mmproj": "/data/models/my-qwen-mmproj.gguf"
    }
  }
}
```

`gemma` is optional; `qwen` is the default. Select with `--model gemma`.

## 3. Verify

```bash
ocr --status            # is the resident server up?
ocr --keep              # load the model and keep it resident
ocr --fast image.jpg    # tesseract path, no model needed
ocr image.jpg           # model path, automatic tesseract fallback
```

Model loading takes a minute or two; `--keep` avoids paying that cost on every
invocation. The resident server listens only on `127.0.0.1:18931` and can be
stopped with `ocr --off`.

## Memory notes

- The model is loaded on the GPU with `-ngl auto`; it also works on CPU, just
  slower.
- Vision tokens are bounded by `CTX=8192`, `BATCH=1024`, `UBATCH=1024`. An A4
  page at 300 DPI needs roughly 1k image tokens for small table digits to
  survive the encoder.
- Reasoning is enabled with a 256-token budget, which improves Arabic
  verification without a visible long “thinking” phase.

## Licensing

Model files have their own licenses (for example Qwen and Gemma terms). This
repository does not redistribute them.
