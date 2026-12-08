{
  config,
  lib,
  ...
}:
with lib; let
  cfg = config.optionalModules.nixos.openrgb;
in {
  options.optionalModules.nixos.openrgb = {
    enable = mkEnableOption "OpenRGB for RGB lighting control";
  };

  config = mkIf cfg.enable {
    # Runs the SDK server as root for SMBus/I2C access; the GUI connects as a client.
    services.hardware.openrgb.enable = true;
  };
}
