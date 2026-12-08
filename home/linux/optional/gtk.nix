{
  lib,
  config,
  osConfig,
  mylib,
  ...
}: let
  # Installed system-wide by the NixOS catppuccin cursors port
  cursors = osConfig.catppuccin.cursors;
in {
  config = lib.mkIf config.optionalModules.linux.niri.enable {
    # GTK apps read the cursor from here (through the settings portal); niri's own
    # cursor is set in niri/default.nix.
    dconf.settings."org/gnome/desktop/interface" = {
      cursor-theme = "catppuccin-${cursors.flavor}-${cursors.accent}-cursors";
      cursor-size = mylib.display.cursorSize;
    };

    # The icon theme comes from the catppuccin gtk.icon port
    gtk = {
      enable = true;
      colorScheme = "dark";
      gtk4.theme = config.gtk.theme;
      # Keep GTK's own text size: niri scales whole windows down to macOS proportions
      # instead (toolkitScale in niri/default.nix assumes this size). Set explicitly so
      # dconf drops any smaller size written earlier.
      font = {
        inherit (mylib.fonts.ui) name;
        size = mylib.display.gtkDefaultPt;
      };
    };
  };
}
