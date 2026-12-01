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
    # keyd sees every key at the evdev level, so a tap only counts when no
    # other key was pressed in between. fcitx5 cannot tell that on its own:
    # niri swallows Mod+<key> shortcuts, so fcitx5 would see a bare Super tap.
    services.keyd = {
      enable = true;
      keyboards.default = {
        ids = ["*"];
        settings = {
          # keyd does not see the mouse, so a long hold (e.g. Mod+drag in niri)
          # must not count as a tap.
          global.overload_tap_timeout = 250;
          # Muhenkan is otherwise unused on a US layout; fcitx5 binds it to its
          # trigger key in home/linux/optional/ime.nix.
          main.${cfg.key} = "overload(${layers.${cfg.key}}, muhenkan)";
        };
      };
    };
  };
}
