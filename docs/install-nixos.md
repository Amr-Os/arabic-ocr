# NixOS and Nix

## Run without installing

```bash
nix run github:Amr-Os/arabic-ocr -- --fast image.jpg
```

The flake wraps `ocr` with Python, tesseract (including Arabic data),
poppler, `wl-clipboard`, `xclip`, `zenity`, and `llama-cpp` on `PATH`.

## Install with a flake

Add the input:

```nix
{
  inputs.arabic-ocr.url = "github:Amr-Os/arabic-ocr";

  outputs = { self, nixpkgs, arabic-ocr, ... }: {
    nixosConfigurations.myhost = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      modules = [{
        environment.systemPackages = [
          arabic-ocr.packages.x86_64-linux.default
        ];
      }];
    };
  };
}
```

Or for one user:

```bash
nix profile install github:Amr-Os/arabic-ocr
```

## Home Manager

```nix
{ inputs, pkgs, ... }: {
  home.packages = [ inputs.arabic-ocr.packages.${pkgs.system}.default ];
}
```

After rebuilding, use the normal commands:

```bash
ocr --fast image.jpg
ocr --status
```

## Models

The Nix package provides `llama-server`/`llama-mtmd-cli`, but not the
multi-gigabyte GGUF files. Put them under:

```text
~/.local/share/ocr/models/Qwen3.5-9B-GGUF/
```

or set `model_root` in `~/.config/ocr/config.json`. See
[docs/models.md](models.md).

## Optional GUI

The correction GUI is a Python 3.11 venv with PyQt6, so it is installed per
user and **not** part of the Nix package:

```bash
git clone https://github.com/Amr-Os/arabic-ocr.git
cd arabic-ocr
nix develop
./install.sh --with-gui
```

NixOS is not a supported platform for the prebuilt PyQt6 wheels in every
configuration. If Qt fails to start, run `ocr --xal-status` and check the
error; the CLI and tesseract path are unaffected. Alternatives are to package
X-AnyLabeling in nixpkgs, or run the GUI inside a `distrobox`/container.

## Notes

- `ocr` stores state under `$XDG_CACHE_HOME/ocr` and
  `$XDG_DATA_HOME/ocr`, so it works with a read-only Nix store.
- Arabic tesseract data comes from the nixpkgs tesseract wrapper (all
  languages); verify with `tesseract --list-langs`.
- Use `nix develop` for `uv`, `shellcheck`, and the GUI prerequisites.
