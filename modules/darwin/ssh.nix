{vars, ...}: {
  # Authorized keys come from modules/base/ssh.nix.
  services.openssh = {
    enable = true;
    extraConfig = ''
      PasswordAuthentication no
      KbdInteractiveAuthentication no
      PermitRootLogin no
      AllowUsers ${vars.username}
    '';
  };
}
