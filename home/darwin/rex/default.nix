{
  config,
  lib,
  mylib,
  pkgs,
  ...
}: let
  # Rex is distributed outside Homebrew; the app keeps the server and the CLI here.
  rex = "${config.home.homeDirectory}/Library/Application Support/com.superlogical.rex/RexServer/Versions/Current/Rex Server.app/Contents/MacOS/rex";
  rexSocket = "${config.home.homeDirectory}/Library/Application Support/rex/server.sock";

  themeFile = "catppuccin-${config.catppuccin.flavor}.conf";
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

  # App settings live in user defaults rather than init.lua.
  targets.darwin.defaults."com.superlogical.rex" = {
    "Workspace.appearance" = "dark";
    "Workspace.interfaceStyle" = "blendTheme";
    "Workspace.usesPaneGlass" = true;

    # Match Ghostty. Rex lists only monospaced families, hence the Mono variant.
    "Workspace.terminalFontName" = "${mylib.fonts.mono.name} Mono";
    "Workspace.terminalFallbackFontNames" = [mylib.fonts.monoJa.name];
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
  programs.codex.settings = {
    permissions.rex = {
      description = "Workspace access plus the Rex server socket";
      extends = ":workspace";
      network = {
        enabled = true;
        mode = "limited";
        unix_sockets.${rexSocket} = "allow";
      };
    };
    # Without the proxy, an enabled network is unrestricted rather than limited to the socket.
    features.network_proxy.enabled = true;
  };

  # Keep a default the user chose; default_permissions can't be combined with sandbox_mode.
  home.activation.rexCodexDefaultPermissions = lib.hm.dag.entryAfter ["codexMutableSettings"] (
    lib.hm.generators.mkImpureConfigMerger {
      inherit pkgs;
      format = "toml";
      empty = "{}";
      jqOperation = ''
        if $dynamic | has("default_permissions") or has("sandbox_mode")
        then $dynamic
        else $static * $dynamic
        end
      '';
      path = "${config.home.homeDirectory}/.codex/config.toml";
      staticSettings = (pkgs.formats.toml {}).generate "rex-codex-default-permissions.toml" {
        default_permissions = "rex";
      };
      mode = "600";
    }
  );
}
