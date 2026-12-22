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
