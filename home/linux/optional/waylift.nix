# Counterpart of RTX Video on Windows: upscales the videos in browsers and converts them to HDR.
{
  lib,
  config,
  inputs,
  ...
}:
with lib;
let
  cfg = config.optionalModules.linux.waylift;
in {
  imports = [inputs.waylift.homeModules.default];

  options.optionalModules.linux.waylift = {
    enable = mkEnableOption "AI upscaling and HDR conversion of videos on NVIDIA RTX GPUs";

    extraConfig = mkOption {
      type = types.attrsOf types.anything;
      default = {};
      example = {quality = "high";};
      description = "Further options of `programs.waylift`.";
    };
  };

  config = mkIf cfg.enable {
    programs.waylift = mkMerge [
      {
        enable = true;
        indicator = mkDefault true;
      }
      cfg.extraConfig
    ];

    wayland.windowManager.niri.settings.binds."Mod+Alt+V".spawn = [(getExe config.programs.waylift.package) "toggle"];
  };
}
