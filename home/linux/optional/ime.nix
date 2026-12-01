{
  inputs,
  lib,
  config,
  ...
}:
with lib; let
  guiEnabled = config.optionalModules.linux.gnome.enable || config.optionalModules.linux.niri.enable;
in {
  imports = [inputs.nix-hazkey.homeModules.hazkey];

  config = mkIf guiEnabled {
    services.hazkey.enable = true;

    i18n.inputMethod = {
      enable = true;
      type = "fcitx5";
      fcitx5 = {
        waylandFrontend = true;

        # Shift_L is fcitx5's default AltTriggerKeys; it swallows the press, so
        # Hazkey never sees it and Shift+uppercase can't enter direct input.
        settings.globalOptions = {
          "Hotkey/AltTriggerKeys" = {};
          # Muhenkan is what keyd sends for a modifier tap on hosts that enable
          # optionalModules.nixos.imeTapToggle.
          "Hotkey/TriggerKeys" = {
            "0" = "Control+space";
            "1" = "Zenkaku_Hankaku";
            "2" = "Muhenkan";
          };
        };

        # Preconfigure Hazkey in the Fcitx profile.
        settings.inputMethod = {
          GroupOrder = {
            "0" = "Default";
          };
          "Groups/0" = {
            Name = "Default";
            "Default Layout" = "us";
            DefaultIM = "hazkey";
          };
          "Groups/0/Items/0" = {
            Name = "keyboard-us";
            Layout = "";
          };
          "Groups/0/Items/1" = {
            Name = "hazkey";
            Layout = "";
          };
        };
      };
    };
  };
}
