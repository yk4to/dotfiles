{
  lib,
  config,
  inputs,
  ...
}:
with lib; let
  cfg = config.optionalModules.nixos.niri;
in {
  imports = [inputs.noctalia.nixosModules.default];

  options.optionalModules.nixos.niri = {
    enable = mkEnableOption "Niri window manager";
  };

  config = mkIf cfg.enable {
    # The fork adds the `scale-factor` window rule; nixpkgs' recipe builds it as is.
    # version and cargoHash are pinned to the fork's base release, so a newer niri in
    # nixpkgs doesn't break the build. Update them when the fork is rebased.
    # An overlay also gives the home-manager module the same binary for config checks.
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

    # Only for the services Noctalia uses; Home Manager installs and runs it.
    # power-profiles-daemon also keeps nixos-hardware from enabling TLP.
    programs.noctalia = {
      enable = true;
      package = null;
      recommendedServices.enable = true;
    };
  };
}
