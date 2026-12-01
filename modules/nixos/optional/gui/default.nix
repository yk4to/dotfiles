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

    # GDM runs without gnome-session: programs.niri pins displayManager.defaultSession.
    # It also turns on accounts-daemon for its user list.
    services.displayManager.gdm.enable = true;

    services = {
      # Accessibility bus GTK apps connect to
      gnome.at-spi2-core.enable = true;
      # TLS for GIO, used by gvfs and GTK apps
      gnome.glib-networking.enable = true;
      # Thunderbolt device authorization
      hardware.bolt.enable = true;
      # Printer setup GUI
      system-config-printer.enable = mkIf config.services.printing.enable true;
    };

    # gvfs admin:// and System Monitor's process actions go through pkexec
    security.polkit.enablePkexecWrapper = true;

    environment = {
      systemPackages = with pkgs; [
        adwaita-icon-theme
        glib # gsettings
        xdg-user-dirs
        xdg-user-dirs-gtk
      ];

      # Link all of share/ into the system profile, so GSettings schemas, Nautilus
      # extensions and app data of installed packages are found through XDG_DATA_DIRS.
      # https://github.com/NixOS/nixpkgs/issues/47173
      pathsToLink = ["/share"];
    };

    # Creates the XDG user directories on login
    systemd.packages = [pkgs.xdg-user-dirs];
  };
}
