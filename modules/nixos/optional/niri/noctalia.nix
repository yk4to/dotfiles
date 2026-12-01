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
    # Only for the services Noctalia uses; Home Manager installs and runs it.
    # power-profiles-daemon also keeps nixos-hardware from enabling TLP.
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
        # Same cursor size as the session, see mylib.display.cursorSize
        cursor.size = mylib.display.cursorSize;
      };
      cursorTheme = {
        package = config.catppuccin.sources.cursors."${cursors.flavor}${lib.toSentenceCase cursors.accent}";
        name = "catppuccin-${cursors.flavor}-${cursors.accent}-cursors";
      };
    };
  };
}
