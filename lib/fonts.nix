# Fonts by role, for the system font modules and the apps that name them.
# mylib is built without pkgs, so each `package` takes it.
{lib}: rec {
  # Terminals: JetBrains Mono, then UDEV Gothic for Japanese. UDEV Gothic's Latin half is
  # JetBrains Mono as well; the 3:5 variant keeps it at its full 0.6em width.
  mono = {
    name = "JetBrainsMono Nerd Font";
    package = pkgs: pkgs.nerd-fonts.jetbrains-mono;
  };
  monoJa = {
    name = "UDEV Gothic 35LG";
    package = pkgs: pkgs.udev-gothic;
  };

  # Editors place glyphs by their advances rather than on a cell grid, so the 3:5 variant's
  # 1.0em full width leaves no gap there. LG keeps JetBrains Mono's ligatures and variants.
  editor = {
    name = "UDEV Gothic 35NFLG";
    package = pkgs: pkgs.udev-gothic-nf;
  };

  # fontconfig's sans-serif and serif. Korean and Chinese text gets its own regional face
  # (the cjk-lang rules in modules/nixos/optional/gui/fonts.nix).
  sans = {
    name = "Noto Sans CJK JP";
    package = pkgs: pkgs.noto-fonts-cjk-sans;
  };
  serif = {
    name = "Noto Serif CJK JP";
    package = pkgs: pkgs.noto-fonts-cjk-serif;
  };
  emoji = {
    name = "Noto Color Emoji";
    package = pkgs: pkgs.noto-fonts-color-emoji;
  };

  # GTK's UI font (Linux only), also used for Latin-script web pages in Zen.
  ui = {
    name = "Adwaita Sans";
    package = pkgs: pkgs.adwaita-fonts;
  };

  # A terminal's font list: the primary font, then the Japanese fallback.
  terminal = [mono monoJa];

  # The packages of the given roles.
  packages = pkgs: map (role: role.package pkgs);

  # A CSS font-family value; generic families stay unquoted.
  css = let
    generic = ["serif" "sans-serif" "monospace" "system-ui" "ui-monospace"];
  in
    lib.concatMapStringsSep ", " (name:
      if builtins.elem name generic
      then name
      else "'${name}'");
}
