{
  config,
  lib,
  pkgs,
  ...
}:
with lib; let
  cfg = config.optionalModules.nixos.gui;
in {
  options.optionalModules.nixos.gui = {
    enable = mkEnableOption "Generic GUI Settings";
  };

  config = mkIf cfg.enable {
    services.xserver = {
      # Enable the X11 windowing system.
      enable = true;

      xkb.layout = "us";
    };

    # Works without gnome-session since programs.niri pins the default session
    services.displayManager.gdm.enable = true;

    services = {
      gnome.at-spi2-core.enable = true;
      gnome.glib-networking.enable = true;
      hardware.bolt.enable = true;
      system-config-printer.enable = mkIf config.services.printing.enable true;
    };

    # For gvfs admin:// and System Monitor
    security.polkit.enablePkexecWrapper = true;

    environment = {
      systemPackages = with pkgs; [
        adwaita-icon-theme
        glib
        xdg-user-dirs
        xdg-user-dirs-gtk
      ];

      # Lets GSettings schemas and Nautilus extensions be found via XDG_DATA_DIRS
      pathsToLink = ["/share"];
    };

    systemd.packages = [pkgs.xdg-user-dirs];
  };
}
