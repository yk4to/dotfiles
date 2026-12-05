{
  config,
  lib,
  pkgs,
  machines,
  vars,
  ...
}: let
  # Rex is distributed outside Homebrew; the app keeps the server and the CLI here.
  rex = "${config.home.homeDirectory}/Library/Application Support/com.superlogical.rex/RexServer/Versions/Current/Rex Server.app/Contents/MacOS/rex";
  rexSocket = "${config.home.homeDirectory}/Library/Application Support/rex/server.sock";

  codexPermissions = pkgs.writers.writePython3 "rex-codex-permissions" {
    libraries = [pkgs.python3Packages.tomlkit];
    flakeIgnore = ["E501"];
  } (builtins.readFile ./codex-permissions.py);

  themeFile = "catppuccin-${config.catppuccin.flavor}.conf";

  # Linux machines run a personal Rex server (home/base/rex).
  linuxHosts = builtins.attrNames (lib.filterAttrs (_: m: lib.hasSuffix "linux" m.system) machines);
in {
  # Use the app's CLI so it always matches the app's server; linking it also puts it on PATH outside Rex.
  programs.rex.package = pkgs.runCommand "rex-app-cli" {meta.mainProgram = "rex";} ''
    mkdir -p $out/bin
    ln -s ${lib.escapeShellArg rex} $out/bin/rex
    ln -s rex $out/bin/rex-open
  '';
  # The link has no terminfo or ssh guard to install; `rex terminfo setup` below installs both.
  programs.rex.terminfo = false;
  programs.rex.sshGuard = false;

  # Declare the Linux hosts on the Mac's server; the icon matches what Add Remote Host… sets.
  programs.rex.config = lib.mkAfter (lib.concatMapStrings (host: ''
      rex.host({ label = "${host}", endpoints = { "ssh://${vars.username}@${host}" }, icon = "globe" })
    '')
    linuxHosts);

  # App settings live in user defaults rather than init.lua.
  targets.darwin.defaults."com.superlogical.rex" = {
    "Workspace.appearance" = "dark";
    "Workspace.interfaceStyle" = "blendTheme";
    "Workspace.usesPaneGlass" = true;

    # Match Ghostty. Rex lists only monospaced families, hence the Mono variant.
    "Workspace.terminalFontName" = "JetBrainsMono Nerd Font Mono";
    "Workspace.terminalFallbackFontNames" = ["UDEV Gothic 35LG"];
    "Workspace.terminalFontPointSize" = config.optionalModules.base.ghostty.fontSizeInPt;
    "Workspace.terminalFontSmoothing" = true;
    "Workspace.terminalCursorStyle" = "bar";

    # Let the CLI perform app actions, such as importing the theme below.
    "rex.client.remoteControl" = true;
  };

  # Rex has no Catppuccin built in, but it can import Ghostty themes.
  xdg.configFile."rex/themes/${themeFile}" = {
    source = "${config.catppuccin.sources.ghostty}/${themeFile}";
    # Importing selects the theme; it needs Remote Control turned on in the app's settings.
    onChange = ''
      if [ -x "${rex}" ]; then
        run "${rex}" --autostart=false do client.theme.import path="${config.xdg.configHome}/rex/themes/${themeFile}" || true
      fi
    '';
  };

  # Guard written by `rex terminfo setup`: fall back to xterm-256color on hosts without xterm-rex.
  programs.ssh.includes = ["~/.config/rex/ssh_config"];

  home.activation.rexTerminfo = lib.hm.dag.entryAfter ["writeBoundary"] ''
    if [ -x "${rex}" ]; then
      # Rex verifies the ssh guard with ssh, which is not on the activation PATH.
      run env PATH="$PATH:/usr/bin" "${rex}" terminfo setup || true
    fi
  '';

  # Codex's sandbox blocks the Rex socket, so `rex` fails inside Codex without this profile.
  home.activation.rexCodexPermissions = lib.hm.dag.entryAfter ["writeBoundary"] ''
    if [ -d "${config.home.homeDirectory}/.codex" ]; then
      run ${codexPermissions} "${config.home.homeDirectory}/.codex/config.toml" "${rexSocket}" || true
    fi
  '';
}
