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
    # keyring GUI
    programs.seahorse.enable = true;

    # Used by Noctalia: power profile, battery and Bluetooth panels. Enabling
    # power-profiles-daemon also keeps nixos-hardware from switching laptops to TLP.
    services.power-profiles-daemon.enable = true;
    services.upower.enable = true;
    hardware.bluetooth.enable = true;
  };
}
