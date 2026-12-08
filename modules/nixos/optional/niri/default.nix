{
  lib,
  config,
  inputs,
  ...
}:
with lib; let
  cfg = config.optionalModules.nixos.niri;
in {
  options.optionalModules.nixos.niri = {
    enable = mkEnableOption "Niri window manager";
  };

  config = mkIf cfg.enable {
    # Fork with extra window rules; update version and cargoHash when it is rebased.
    nixpkgs.overlays = [
      (_: prev: {
        niri = prev.niri.overrideAttrs {
          version = "26.04";
          src = inputs.niri-src;
          cargoHash = "sha256-gfnalA3qI3a9h3PvsxgQLCrzapfjLLkxhTMJpwRh+ro=";
        };
      })
    ];

    programs.niri.enable = true;
    programs.seahorse.enable = true;

    # Lets apps in FHS envs with a narrowed PATH (e.g. Claude) open links.
    xdg.portal.xdgOpenUsePortal = true;
  };
}
