{
  pkgs,
  lib,
  config,
  ...
}: {
  # Nautilus and the services it relies on. programs.niri also uses it as the portal's
  # file chooser.
  config = lib.mkIf config.optionalModules.nixos.gui.enable {
    services = {
      # Trash, MTP, network shares and admin://
      gvfs.enable = true;
      # Mounting drives
      udisks2.enable = true;
      # Search (dbus-activated indexer)
      gnome.localsearch.enable = true;
      gnome.tinysparql.enable = true;
      # Quick preview (space)
      gnome.sushi.enable = true;
      # Network printers and shares in "Other Locations"
      avahi.enable = true;
    };

    # Open folders in Nautilus rather than other apps that claim directories (Baobab, VS Code)
    xdg.mime.defaultApplications."inode/directory" = "org.gnome.Nautilus.desktop";

    environment = {
      systemPackages = with pkgs; [
        nautilus
        glycin-thumbnailer # images
        gst-thumbnailers # audio and video
      ];

      # Property pages provided by Papers, Showtime and others
      sessionVariables.NAUTILUS_4_EXTENSION_DIR = "${config.system.path}/lib/nautilus/extensions-4";
    };
  };
}
