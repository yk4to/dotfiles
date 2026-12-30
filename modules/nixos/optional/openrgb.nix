{
  config,
  lib,
  ...
}:
with lib;
let
  cfg = config.optionalModules.nixos.openrgb;
in {
  options.optionalModules.nixos.openrgb = {
    enable = mkEnableOption "OpenRGB for RGB lighting control";
    openFirewall = mkEnableOption "access to the SDK server from the LAN, for Homebridge";
  };

  config = mkIf cfg.enable (mkMerge [
    {
      # Runs the SDK server as root for SMBus/I2C access; the GUI connects as a client.
      services.hardware.openrgb.enable = true;
    }
    (mkIf cfg.openFirewall {
      # IPv4 only, so the unauthenticated server stays behind NAT.
      services.hardware.openrgb.server.host = "0.0.0.0";
      networking.firewall.allowedTCPPorts = [config.services.hardware.openrgb.server.port];
    })
  ]);
}
