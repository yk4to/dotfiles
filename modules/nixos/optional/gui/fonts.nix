{
  pkgs,
  lib,
  config,
  ...
}: {
  config = lib.mkIf config.optionalModules.nixos.gui.enable {
    fonts = {
      packages = with pkgs; [
        # system fonts
        noto-fonts-cjk-serif
        noto-fonts-cjk-sans
        noto-fonts-color-emoji

        nerd-fonts.jetbrains-mono

        # GTK's UI font (gtk.font in home/linux/optional/gtk.nix)
        adwaita-fonts

        # other fonts
        udev-gothic
        udev-gothic-nf
      ];
      fontDir.enable = true;
      fontconfig = {
        defaultFonts = {
          serif = ["Noto Serif CJK JP" "Noto Color Emoji"];
          sansSerif = ["Noto Sans CJK JP" "Noto Color Emoji"];
          monospace = ["JetBrainsMono Nerd Font" "Noto Color Emoji"];
          emoji = ["Noto Color Emoji"];
        };
      };
    };
  };
}
