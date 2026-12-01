{
  pkgs,
  lib,
  config,
  ...
}: {
  config = lib.mkIf config.optionalModules.nixos.gui.enable {
    services = {
      gvfs.enable = true;
      udisks2.enable = true;
      gnome.localsearch.enable = true;
      gnome.tinysparql.enable = true;
      gnome.sushi.enable = true;
      avahi.enable = true;
    };

    # Otherwise Baobab or VS Code may open folders
    xdg.mime.defaultApplications."inode/directory" = "org.gnome.Nautilus.desktop";

    environment = {
      systemPackages = with pkgs; [
        nautilus
        glycin-thumbnailer
        gst-thumbnailers
      ];

      sessionVariables.NAUTILUS_4_EXTENSION_DIR = "${config.system.path}/lib/nautilus/extensions-4";
    };
  };
}
