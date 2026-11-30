{
  description = "Local Arabic-first OCR (CLI + optional X-AnyLabeling correction GUI)";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs = { self, nixpkgs }:
    let
      systems = [ "x86_64-linux" "aarch64-linux" ];
      forAll = f: nixpkgs.lib.genAttrs systems
        (system: f nixpkgs.legacyPackages.${system});
    in {
      packages = forAll (pkgs:
        let
          runtimeDeps = with pkgs; [
            python3
            tesseract
            poppler-utils
            wl-clipboard
            xclip
            zenity
            curl
            llama-cpp
          ];
        in rec {
          default = ocr;

          ocr = pkgs.stdenv.mkDerivation {
            pname = "arabic-ocr";
            version = "0.1.0";
            src = ./.;
            nativeBuildInputs = [ pkgs.makeWrapper ];
            dontBuild = true;

            installPhase = ''
              runHook preInstall
              mkdir -p $out/bin $out/share/doc/ocr $out/share/applications
              install -m755 bin/ocr bin/ocr-gui bin/ocr-xal bin/ocr-lines \
                bin/ocr-dataset bin/ocr-install-gui $out/bin/
              install -m644 config.example.json README.md README.en.md \
                $out/share/doc/ocr/
              sed "s|@BINDIR@|$out/bin|g" desktop/ocr.desktop.in \
                > $out/share/applications/ocr.desktop
              for f in $out/bin/ocr $out/bin/ocr-gui; do
                wrapProgram "$f" --prefix PATH : \
                  ${pkgs.lib.makeBinPath runtimeDeps}
              done
              runHook postInstall
            '';

            meta = with pkgs.lib; {
              description = "Arabic-first local OCR from images and PDFs";
              homepage = "https://github.com/Amr-Os/arabic-ocr";
              license = licenses.mit;
              mainProgram = "ocr";
              platforms = platforms.linux;
            };
          };
        });

      apps = forAll (pkgs: {
        default = {
          type = "app";
          program = "${self.packages.${pkgs.system}.ocr}/bin/ocr";
        };
      });

      devShells = forAll (pkgs: {
        default = pkgs.mkShell {
          packages = with pkgs; [
            python3
            tesseract
            poppler-utils
            wl-clipboard
            zenity
            llama-cpp
            uv
            shellcheck
          ];
          shellHook = ''
            echo "ocr dev shell — run ./install.sh --with-gui to install the optional GUI"
          '';
        };
      });
    };
}
