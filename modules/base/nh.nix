{
  config,
  vars,
  ...
}: {
  programs.nh = {
    enable = true;

    # Sets `NH_FLAKE`, so `nh os/darwin switch` works from any directory
    flake = "${config.users.users.${vars.username}.home}/dotfiles";

    # Replaces `nix.gc`
    clean = {
      enable = true;
      extraArgs = "--keep 5 --keep-since 7d";
    };
  };

  environment.variables.NH_SHOW_ACTIVATION_LOGS = "1";
}
