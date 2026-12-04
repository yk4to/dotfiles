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

  # Sets the Web UI login from the secret before each start. `--creds` only replaces the
  # login in sunshine_state.json and keeps the paired clients there. An empty config is
  # enough, since the state file's location doesn't depend on it.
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

      # nixpkgs builds Sunshine without CUDA, which NVENC needs for frames captured with KMS
      package = pkgs.sunshine.override {cudaSupport = true;};

      # Starts with graphical-session.target, so it needs a logged-in niri session
      autoStart = true;

      # KMS capture reads the framebuffer directly, which takes CAP_SYS_ADMIN
      capSysAdmin = true;

      # Only reachable over Tailscale, whose interface is trusted by the firewall
      openFirewall = false;

      settings = {
        # niri lacks wlr-export-dmabuf, so Sunshine's wlroots capture can't be used
        capture = "kms";
        encoder = "nvenc";
      };
    };

    # The package's modules-load.d asks for uhid (virtual HID devices), but NixOS doesn't
    # read it from packages
    boot.kernelModules = ["uhid"];

    # Web UI password, with the username from vars.nix
    age.secrets.sunshine-password = {
      file = "${inputs.secrets}/sunshine.age";
      owner = vars.username;
      mode = "400";
    };

    systemd.user.services.sunshine.serviceConfig.ExecStartPre = "${setCredentials}";

    # Prebuilt CUDA packages, since cache.nixos.org doesn't carry them
    nix.settings = {
      substituters = ["https://cache.nixos-cuda.org"];
      trusted-public-keys = ["cache.nixos-cuda.org:74DUi4Ye579gUqzH4ziL9IyiJBlDpMRn9MBN8oNan9M="];
    };
  };
}
