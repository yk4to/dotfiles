{inputs, ...}: {
  imports = [
    ./hardware-configuration.nix
    ./disk-config.nix
    inputs.disko.nixosModules.disko
  ];

  optionalModules.nixos = {
    # docker.enable = true;
    # wsl.enable = true;
    tailscale.enable = true;
    githubRunners = {
      enable = true;
      repository = "nullpo-lab/rest-in-meme";
      pools = {
        ci.count = 3;
        ci.labels = ["kamino"];
        # Long, network-bound data fetches; kept apart so they never hold up CI or deploys,
        # and capped at two so one IP does not hammer the sources.
        fetch = {
          count = 2;
          labels = ["kamino-fetch"];
          memory = "3g";
        };
      };
    };
  };

  boot = {
    loader = {
      systemd-boot.enable = true;
      efi = {
        canTouchEfiVariables = true;
        efiSysMountPoint = "/boot";
      };
    };
  };

  services.openssh.settings = {
    KbdInteractiveAuthentication = false;
    PasswordAuthentication = false;
    PermitRootLogin = "no";
  };
}
