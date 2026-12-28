{pkgs, ...}: let
  # No Homebrew cask, and the App Store build is paid. Bump along with the `punktfunk` flake input.
  punktfunk = pkgs.stdenvNoCC.mkDerivation (finalAttrs: {
    pname = "punktfunk";
    version = "0.49.0";

    src = pkgs.fetchurl {
      url = "https://git.unom.io/unom/punktfunk/releases/download/v${finalAttrs.version}/Punktfunk-${finalAttrs.version}.dmg";
      hash = "sha256-wRB3cK82WriPMR6Gm++r5MXFTW/DIkES82yyl6vynhg=";
    };

    nativeBuildInputs = [pkgs._7zz];
    sourceRoot = ".";
    unpackPhase = "7zz x -snld $src";
    # Fixups would break the notarized signature
    dontFixup = true;
    installPhase = ''
      mkdir -p $out/Applications
      cp -R Punktfunk.app $out/Applications/
    '';

    meta.platforms = pkgs.lib.platforms.darwin;
  });
in {
  home.packages = [punktfunk];
}
