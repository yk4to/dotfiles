{
  config,
  lib,
  ...
}:
with lib; let
  cfg = config.optionalModules.nixos.imeTapToggle;

  # keyd layer that keeps the key working as a modifier while it is held
  layers = {
    leftmeta = "meta";
    rightmeta = "meta";
    leftalt = "alt";
    rightalt = "altgr";
  };
in {
  options.optionalModules.nixos.imeTapToggle = {
    enable = mkEnableOption "toggling the IME by tapping a modifier key alone";

    key = mkOption {
      type = types.enum (attrNames layers);
      example = "leftalt";
      description = "Modifier key (keyd name) whose tap toggles the IME.";
    };
  };

  config = mkIf cfg.enable {
    # Detect taps in keyd: niri swallows Mod+<key>, so fcitx5 would see a bare tap.
    services.keyd = {
      enable = true;
      keyboards.default = {
        ids = ["*"];
        settings = {
          # keyd can't see the mouse, so a long hold (Mod+drag) isn't a tap.
          global.overload_tap_timeout = 250;
          # Muhenkan is fcitx5's trigger key (home/linux/optional/ime.nix).
          main.${cfg.key} = "overload(${layers.${cfg.key}}, muhenkan)";
        };
      };
    };
  };
}
