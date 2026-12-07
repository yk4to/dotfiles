{
  pkgs,
  lib,
  config,
  mylib,
  ...
}: let
  fonts = mylib.fonts;
in {
  config = lib.mkIf config.optionalModules.nixos.gui.enable {
    fonts = {
      # noto-fonts-cjk-sans and -serif carry every regional face, Mono included.
      packages = fonts.packages pkgs (fonts.terminal ++ [fonts.editor fonts.sans fonts.serif fonts.emoji fonts.ui]);
      fontDir.enable = true;
      fontconfig = {
        defaultFonts = {
          serif = [fonts.serif.name fonts.emoji.name];
          sansSerif = [fonts.sans.name fonts.emoji.name];
          monospace = [fonts.mono.name fonts.emoji.name];
          emoji = [fonts.emoji.name];
        };
      };
    };
  };
}
