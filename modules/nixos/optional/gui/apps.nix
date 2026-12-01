{
  pkgs,
  lib,
  config,
  ...
}: {
  config = lib.mkIf config.optionalModules.nixos.gui.enable {
    programs.gnome-disks.enable = true;

    environment.systemPackages = with pkgs; [
      loupe
      papers
      showtime
      decibels
      baobab
      gnome-system-monitor
      gnome-font-viewer
    ];
  };
}
