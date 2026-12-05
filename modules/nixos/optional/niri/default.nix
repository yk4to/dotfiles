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
    # The fork adds the `scale-factor` and `keep-aspect-ratio` window rules; nixpkgs' recipe builds it as is.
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

    # Make xdg-open hand links and files to the desktop portal, which launches the handler
    # from the session with its full PATH. Apps in FHS envs (such as the Claude app, which
    # also narrows PATH and leaves out /etc/profiles/per-user) can then open them too.
    xdg.portal.xdgOpenUsePortal = true;
  };
}
