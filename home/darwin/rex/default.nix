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

  # Linux machines run a personal Rex server (home/linux/rex.nix).
  linuxHosts = builtins.attrNames (lib.filterAttrs (_: m: lib.hasSuffix "linux" m.system) machines);
in {
  # Use the app's CLI so it always matches the app's server.
  programs.rex.package = null;

  # Link the app's CLI into the profile so shells outside Rex find it too.
  home.packages = [
    (pkgs.runCommand "rex-app-cli" {} ''
      mkdir -p $out/bin
      ln -s ${lib.escapeShellArg rex} $out/bin/rex
      ln -s rex $out/bin/rex-open
    '')
  ];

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

  # Rex does not watch the file; reload a running server without starting a new one.
  xdg.configFile."rex/init.lua".onChange = ''
    if [ -x "${rex}" ]; then
      run "${rex}" --autostart=false config reload || true
    fi
  '';

  # Guard written by `rex terminfo setup`: fall back to xterm-256color on hosts without xterm-rex.
  programs.ssh.includes = ["~/.config/rex/ssh_config"];

  home.activation.rexIntegrations = lib.hm.dag.entryAfter ["writeBoundary"] ''
    if [ -x "${rex}" ]; then
      # Rex verifies the ssh guard with ssh, which is not on the activation PATH.
      run env PATH="$PATH:/usr/bin" "${rex}" terminfo setup || true
      run "${rex}" skill setup || true
    fi
  '';

  # Hosts go to the Rex home, so other devices following it (e.g. iOS) see them too.
  # The home keeps them, so let rex start the server if the app is not running.
  home.activation.rexHosts = lib.hm.dag.entryAfter ["writeBoundary"] ''
    if [ -x "${rex}" ] && known=$("${rex}" hosts --json 2>/dev/null); then
      for host in ${lib.escapeShellArgs linuxHosts}; do
        if ! ${lib.getExe pkgs.jq} -e --arg h "$host" '.hosts[] | select(.host.label == $h)' <<<"$known" >/dev/null; then
          run "${rex}" hosts add "$host" "ssh://${vars.username}@$host" || true
        fi
      done
    fi
  '';

  # Codex's sandbox blocks the Rex socket, so `rex` fails inside Codex without this profile.
  home.activation.rexCodexPermissions = lib.hm.dag.entryAfter ["writeBoundary"] ''
    if [ -d "${config.home.homeDirectory}/.codex" ]; then
      run ${codexPermissions} "${config.home.homeDirectory}/.codex/config.toml" "${rexSocket}" || true
    fi
  '';
}
