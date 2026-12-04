{
  config,
  inputs,
  lib,
  pkgs,
  vars,
  ...
}:
with lib; let
  cfg = config.optionalModules.nixos.sunshine;

  # `--creds` replaces only the login in sunshine_state.json, keeping paired clients
  setCredentials = pkgs.writeShellScript "sunshine-set-credentials" ''
    exec ${getExe config.services.sunshine.package} ${pkgs.writeText "empty.conf" ""} \
      --creds ${vars.username} "$(cat ${config.age.secrets.sunshine-password.path})"
  '';
in {
  options.optionalModules.nixos.sunshine = {
    enable = mkEnableOption "Sunshine, a game stream host for Moonlight";
  };

  config = mkIf cfg.enable {
    services.sunshine = {
      enable = true;
      # NVENC needs CUDA for KMS frames, and nixpkgs builds Sunshine without it
      package = pkgs.sunshine.override {cudaSupport = true;};
      autoStart = true;
      capSysAdmin = true;
      # Reached over Tailscale only
      openFirewall = false;
      settings = {
        # niri lacks wlr-export-dmabuf, which Sunshine's wlroots capture needs
        capture = "kms";
        encoder = "nvenc";
      };
    };

    # NixOS doesn't read the package's modules-load.d
    boot.kernelModules = ["uhid"];

    age.secrets.sunshine-password = {
      file = "${inputs.secrets}/sunshine.age";
      owner = vars.username;
      mode = "400";
    };

    systemd.user.services.sunshine.serviceConfig.ExecStartPre = "${setCredentials}";

    nix.settings = {
      substituters = ["https://cache.nixos-cuda.org"];
      trusted-public-keys = ["cache.nixos-cuda.org:74DUi4Ye579gUqzH4ziL9IyiJBlDpMRn9MBN8oNan9M="];
    };
  };
}
