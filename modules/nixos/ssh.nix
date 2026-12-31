{...}: {
  services.openssh = {
    enable = true;

    settings = {
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      PermitRootLogin = "no";

      # NixOS defaults plus hmac-sha2-256, the only MAC the Rex iOS app offers.
      Macs = [
        "hmac-sha2-512-etm@openssh.com"
        "hmac-sha2-256-etm@openssh.com"
        "umac-128-etm@openssh.com"
        "hmac-sha2-256"
      ];
    };
  };

  # Disable this to prevent conflict with services.gnome.gcr-ssh-agent.enable.
  # programs.ssh.startAgent = true;
}
