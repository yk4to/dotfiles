{
  config,
  inputs,
  lib,
  vars,
  ...
}:
with lib;
let
  cfg = config.optionalModules.nixos.pods;
in {
  options.optionalModules.nixos.pods = {
    enable = mkEnableOption "Pods, AirPods controls and microphone";
  };

  config = mkIf cfg.enable {
    hardware.bluetooth = {
      enable = true;
      # Pods needs the advertisement monitor for the case battery and auto connect.
      settings.General.Experimental = true;
    };

    # Forwards double and triple presses of the stem to media players.
    systemd.user.services.mpris-proxy.wantedBy = ["default.target"];

    home-manager.users.${vars.username} = {
      imports = [inputs.pods.homeManagerModules.default];
      services.pods.enable = true;
    };
  };
}
