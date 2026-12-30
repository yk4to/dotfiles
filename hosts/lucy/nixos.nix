{inputs, ...}: {
  imports =
    [
      ./hardware-configuration.nix
      ./disk-config.nix
      inputs.disko.nixosModules.disko
    ]
    ++ (with inputs.nixos-hardware.nixosModules; [
      common-cpu-amd
      common-cpu-amd-pstate
      common-pc
      common-pc-ssd
    ]);

  optionalModules.nixos = {
    docker.enable = true;
    gui.enable = true;
    imeTapToggle = {
      enable = true;
      key = "leftmeta";
    };
    niri = {
      enable = true;
      autoLogin = true;
    };
    nvidia.enable = true;
    openrgb = {
      enable = true;
      openFirewall = true;
    };
    pods.enable = true;
    punktfunk.enable = true;
    tailscale.enable = true;
  };

  # NOTE: This will be replaced by the secureboot module.
  boot.loader = {
    systemd-boot = {
      enable = true;

      # Windows is on another ESP, so chainload it through the EFI shell.
      # TODO: After installation, boot "EFI Shell", run `map -c` and find the handle
      #   whose `ls <handle>:\EFI` shows `Microsoft`, then uncomment the entry below.
      # ref: https://wiki.nixos.org/wiki/Dual_Booting_NixOS_and_Windows
      edk2-uefi-shell.enable = true;
      # windows."11" = {
      #   title = "Windows 11";
      #   efiDeviceHandle = "HD1b";
      # };
    };

    efi.canTouchEfiVariables = true;
  };

  boot.plymouth.enable = true;

  services.printing.enable = true;

  # Keep Windows' clock right when dual-booting
  time.hardwareClockInLocalTime = true;

  # Run unpatched dynamic binaries such as VS Code Remote-SSH server.
  programs.nix-ld.enable = true;
}
