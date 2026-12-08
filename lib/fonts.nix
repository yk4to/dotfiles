# Fonts by role; `package` takes pkgs since mylib is built without it.
{lib}: rec {
  # Terminals: 3:5 keeps JetBrains Mono at its full 0.6em width.
  mono = {
    name = "JetBrainsMono Nerd Font";
    package = pkgs: pkgs.nerd-fonts.jetbrains-mono;
  };
  monoJa = {
    name = "UDEV Gothic 35LG";
    package = pkgs: pkgs.udev-gothic;
  };

  # Editors don't use a cell grid, so 3:5's full width leaves no gap; LG keeps ligatures.
  editor = {
    name = "UDEV Gothic 35NFLG";
    package = pkgs: pkgs.udev-gothic-nf;
  };

  # Korean and Chinese faces: see modules/nixos/optional/gui/fonts.nix.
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

  terminal = [mono monoJa];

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
