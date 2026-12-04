{
  config,
  lib,
  pkgs,
  ...
}:
with lib; let
  cfg = config.optionalModules.nixos.sunshine;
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

    # Prebuilt CUDA packages, since cache.nixos.org doesn't carry them
    nix.settings = {
      substituters = ["https://cache.nixos-cuda.org"];
      trusted-public-keys = ["cache.nixos-cuda.org:74DUi4Ye579gUqzH4ziL9IyiJBlDpMRn9MBN8oNan9M="];
    };
  };
}
