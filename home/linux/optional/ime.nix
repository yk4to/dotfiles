{
  inputs,
  lib,
  config,
  ...
}:
with lib; {
  imports = [inputs.nix-hazkey.homeModules.hazkey];

  config = mkIf config.optionalModules.linux.niri.enable {
    services.hazkey.enable = true;

    i18n.inputMethod = {
      enable = true;
      type = "fcitx5";
      fcitx5 = {
        waylandFrontend = true;

        # The default, Shift_L, swallows the press, so Shift+uppercase never reaches Hazkey.
        settings.globalOptions = {
          "Hotkey/AltTriggerKeys" = {};
          # keyd sends Muhenkan for a modifier tap (optionalModules.nixos.imeTapToggle).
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
