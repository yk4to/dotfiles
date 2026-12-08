{
  config,
  inputs,
  isDarwin,
  lib,
  machines,
  vars,
  ...
}: let
  # Move REX_BIN_DIR to the front without duplicating it.
  rexPath = ''
    if [[ -n "$REX_BIN_DIR" ]]; then
      path=("$REX_BIN_DIR" ''${path:#$REX_BIN_DIR})
    fi
  '';

  # On macOS this is the app's CLI (home/darwin/rex).
  rex = lib.getExe config.programs.rex.package;

  # The Mac reaches the Linux servers and they reach it back; the icon matches Add Remote Host….
  otherPlatformHosts = builtins.attrNames (lib.filterAttrs (_: m: m.platform.isDarwin != isDarwin) machines);
in {
  imports = [inputs.rex.homeManagerModules.default];

  programs.rex = {
    enable = true;
    # Each server reads its own init.lua, so remote hosts need it too.
    config =
      builtins.readFile ./init.lua
      + lib.concatMapStrings (host: ''
        rex.host({ label = "${host}", endpoints = { "ssh://${vars.username}@${host}" }, icon = "globe" })
      '')
      otherPlatformHosts;
  };

  # Linux machines run a personal Rex server for the Mac and iOS apps to reach over ssh; lingering is in modules/nixos/rex.nix.
  services.rex.enable = !isDarwin;

  # NixOS and nix-darwin reset PATH, dropping Rex's REX_BIN_DIR; restore it in login shells too.
  # ref: https://www.superlogical.com/rex/docs/automate/cli#nix
  programs.zsh.profileExtra = lib.mkAfter rexPath;
  programs.zsh.initContent = lib.mkAfter rexPath;

  # Rex does not watch the file; reload a running server without starting a new one.
  xdg.configFile."rex/init.lua".onChange = ''
    if [ -x "${rex}" ]; then
      run "${rex}" --autostart=false config reload || true
    fi
  '';

  # Install Rex's skill and session hooks into the agents found here, such as Claude Code and Codex,
  # and have them name the session after their task.
  home.activation.rexSkill = lib.hm.dag.entryAfter ["writeBoundary"] ''
    if [ -x "${rex}" ]; then
      run "${rex}" --autostart=false skill setup --session-naming || true
    fi
  '';
}
