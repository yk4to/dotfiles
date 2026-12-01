{
  pkgs,
  lib,
  config,
  ...
}: {
  # GNOME apps, installed on their own now that the GNOME desktop is gone
  config = lib.mkIf config.optionalModules.nixos.gui.enable {
    programs.gnome-disks.enable = true;

    environment.systemPackages = with pkgs; [
      loupe # image viewer
      papers # document viewer
      showtime # video player
      decibels # audio player
      baobab # disk usage analyzer
      gnome-system-monitor
      gnome-font-viewer
    ];
  };
}
