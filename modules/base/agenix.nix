{
  config,
  pkgs,
  vars,
  inputs,
  isDarwin,
  ...
}: {
  imports = [
    (
      if isDarwin
      then inputs.agenix.darwinModules.default
      else inputs.agenix.nixosModules.default
    )
  ];

  # nixpkgs builds ragenix, so cache.nixos.org has it.
  environment.systemPackages = [pkgs.ragenix];

  age.identityPaths = [
    "/etc/ssh/ssh_host_ed25519_key"
    "${config.users.users.${vars.username}.home}/.ssh/id_ed25519"
  ];
}
