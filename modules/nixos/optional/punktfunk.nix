{
  config,
  inputs,
  lib,
  system,
  vars,
  ...
}:
with lib;
let
  cfg = config.optionalModules.nixos.punktfunk;
in {
  imports = [inputs.punktfunk.nixosModules.default];

  options.optionalModules.nixos.punktfunk = {
    enable = mkEnableOption "Punktfunk, a desktop and game stream host";
  };

  config = mkIf cfg.enable {
    services.punktfunk.host = {
      enable = true;
      # The default builds from our nixpkgs for Mesa's sake, which takes an hour; NVIDIA doesn't need it
      package = inputs.punktfunk.packages.${system}.punktfunk-host;
      users = [vars.username];
      desktopSession = true;
      # Reached over Tailscale only
      openFirewall = false;
      # Would build a patched gamescope from source
      gamescopeHdr = false;
      settings.PUNKTFUNK_CLIPBOARD = "text";
    };
  };
}
