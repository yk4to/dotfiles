{
  pkgs,
  lib,
  config,
  ...
}: {
  # Desktop services and apps for the niri session. They used to come with the GNOME
  # desktop (services.desktopManager.gnome); programs.niri already covers polkit, dconf,
  # gnome-keyring (and its gcr ssh agent) and the gnome/gtk portals.
  config = lib.mkIf config.optionalModules.nixos.gui.enable {
    # GDM runs without gnome-session: programs.niri pins displayManager.defaultSession.
    # It also turns on accounts-daemon for its user list.
    services.displayManager.gdm.enable = true;

    services = {
      # Nautilus: trash, MTP, network shares and admin://
      gvfs.enable = true;
      # Mounting drives from Nautilus and GNOME Disks
      udisks2.enable = true;
      # Nautilus search (dbus-activated indexer)
      gnome.localsearch.enable = true;
      gnome.tinysparql.enable = true;
      # Nautilus quick preview (space)
      gnome.sushi.enable = true;
      # TLS for GIO, used by gvfs and GTK apps
      gnome.glib-networking.enable = true;
      # Accessibility bus GTK apps connect to
      gnome.at-spi2-core.enable = true;

      # Power profile and battery in Noctalia. Enabling power-profiles-daemon also
      # keeps nixos-hardware from switching laptops to TLP.
      power-profiles-daemon.enable = true;
      upower.enable = true;

      # Thunderbolt device authorization
      hardware.bolt.enable = true;
      # Network printers and shares in Nautilus' "Other Locations"
      avahi.enable = true;
      # Printer setup GUI, replacing GNOME Settings' printers panel
      system-config-printer.enable = lib.mkIf config.services.printing.enable true;
    };

    hardware.bluetooth.enable = true;

    # gvfs admin:// and System Monitor's process actions go through pkexec
    security.polkit.enablePkexecWrapper = true;

    # Open folders in Nautilus rather than other apps that claim directories (Baobab, VS Code)
    xdg.mime.defaultApplications."inode/directory" = "org.gnome.Nautilus.desktop";

    programs.gnome-disks.enable = true;

    # cwd tracking for GNOME Console
    programs.bash.vteIntegration = true;
    programs.zsh.vteIntegration = true;

    environment.systemPackages = with pkgs; [
      nautilus
      file-roller
      loupe # image viewer
      papers # document viewer
      showtime # video player
      decibels # audio player
      baobab # disk usage analyzer
      gnome-system-monitor
      gnome-font-viewer
      gnome-console

      # Thumbnailers for Nautilus
      glycin-thumbnailer
      gst-thumbnailers

      adwaita-icon-theme
      glib # gsettings
      xdg-user-dirs
      xdg-user-dirs-gtk
    ];

    # Creates the XDG user directories on login
    systemd.packages = [pkgs.xdg-user-dirs];

    environment = {
      # Link all of share/ into the system profile as GNOME did, so GSettings schemas,
      # Nautilus extensions and app data of installed packages are found through
      # XDG_DATA_DIRS. https://github.com/NixOS/nixpkgs/issues/47173
      pathsToLink = ["/share"];

      # Nautilus property pages provided by Papers, Showtime and others
      sessionVariables.NAUTILUS_4_EXTENSION_DIR = "${config.system.path}/lib/nautilus/extensions-4";
    };
  };
}
