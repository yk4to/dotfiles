{
  lib,
  config,
  inputs,
  vars,
  mylib,
  ...
}: let
  cursors = config.catppuccin.cursors;
in {
  imports = [inputs.noctalia.nixosModules.default];

  config = lib.mkIf config.optionalModules.nixos.niri.enable {
    # Only for its services (power-profiles-daemon also keeps TLP off); Home Manager runs Noctalia.
    programs.noctalia = {
      enable = true;
      package = null;
      recommendedServices.enable = true;
    };

    # Runs on greetd, whose PAM stack includes login's, so gnome-keyring still unlocks
    services.displayManager.noctalia-greeter = {
      enable = true;
      # Noctalia copies its wallpaper, colors and output scales here without a password
      passwordlessSyncUsers = [vars.username];
      settings = {
        keyboard.layout = config.services.xserver.xkb.layout;
        cursor.size = mylib.display.cursorSize;
      };
      cursorTheme = {
        package = config.catppuccin.sources.cursors."${cursors.flavor}${lib.toSentenceCase cursors.accent}";
        name = "catppuccin-${cursors.flavor}-${cursors.accent}-cursors";
      };
    };
  };
}
