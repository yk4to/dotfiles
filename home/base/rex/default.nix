{
  inputs,
  lib,
  ...
}: let
  # Move REX_BIN_DIR to the front without duplicating it.
  rexPath = ''
    if [[ -n "$REX_BIN_DIR" ]]; then
      path=("$REX_BIN_DIR" ''${path:#$REX_BIN_DIR})
    fi
  '';
in {
  imports = [inputs.rex.homeManagerModules.default];

  programs.rex = {
    enable = true;
    # Each server reads its own init.lua, so remote hosts need it too.
    config = builtins.readFile ./init.lua;
  };

  # NixOS and nix-darwin reset PATH, dropping Rex's REX_BIN_DIR; restore it in login shells too.
  # ref: https://www.superlogical.com/rex/docs/automate/cli#nix
  programs.zsh.profileExtra = lib.mkAfter rexPath;
  programs.zsh.initContent = lib.mkAfter rexPath;
}
