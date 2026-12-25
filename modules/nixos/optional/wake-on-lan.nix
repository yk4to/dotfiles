{
  config,
  lib,
  pkgs,
  machines,
  otherMachineNames,
  ...
}:
with lib; let
  cfg = config.optionalModules.nixos.wakeOnLan;

  targets = filterAttrs (name: machine: elem name otherMachineNames && machine ? wakeOnLan) machines;

  mkWakeCommand = name: machine:
    pkgs.writeShellApplication {
      name = "wake-${name}";
      runtimeInputs = [pkgs.wakeonlan];
      text = "wakeonlan ${concatStringsSep " " machine.wakeOnLan.macs}";
    };
in {
  options.optionalModules.nixos.wakeOnLan = {
    enable = mkEnableOption "waking this machine with a magic packet";
    sender = mkEnableOption "`wake-<host>` commands for the machines that can be woken";
  };

  config = mkMerge [
    (mkIf cfg.enable {
      # Magic packet flags. Wi-Fi wakes only from suspend
      networking.networkmanager.settings.connection = {
        "ethernet.wake-on-lan" = 64;
        "wifi.wake-on-wlan" = 8;
      };
    })
    (mkIf cfg.sender {
      environment.systemPackages = mapAttrsToList mkWakeCommand targets;
    })
  ];
}
