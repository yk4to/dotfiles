{
  pkgs,
  lib,
  config,
  vars,
  ...
}: let
  zen = lib.attrByPath ["home-manager" "users" vars.username "programs" "zen-browser"] {enable = false;} config;
in {
  config = lib.mkIf config.optionalModules.nixos.gui.enable {
    programs.gnome-disks.enable = true;

    environment.systemPackages = with pkgs;
      [
        loupe
        papers
        showtime
        decibels
        baobab
        gnome-system-monitor
        gnome-font-viewer
      ]
      # The Claude app runs xdg-open with a narrowed PATH (/usr/bin, /run/current-system/sw/bin
      # and the like) that leaves out the home-manager profile in /etc/profiles/per-user.
      # The browser's `Exec=zen-beta` then isn't found, and "Open in default browser" does
      # nothing. Expose the same browser package system-wide as well.
      ++ lib.optional zen.enable zen.finalPackage;
  };
}
