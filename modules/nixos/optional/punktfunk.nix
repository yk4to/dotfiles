{
  config,
  inputs,
  lib,
  pkgs,
  system,
  vars,
  ...
}:
with lib;
let
  cfg = config.optionalModules.nixos.punktfunk;
  prebuilt = inputs.punktfunk.packages.${system};

  noctalia = config.home-manager.users.${vars.username}.programs.noctalia.package;

  relock = pkgs.writeShellApplication {
    name = "punktfunk-relock";
    runtimeInputs = [
      config.services.punktfunk.host.package
      noctalia
      pkgs.jq
    ];
    text = ''
      # A file, so that it survives this service restarting mid-stream
      marker="$XDG_RUNTIME_DIR/punktfunk-relock"

      punktfunk-host ctl watch --kinds stream.started,stream.stopped |
        jq --unbuffered -r .kind |
        while read -r kind; do
          if [ "$kind" = stream.started ]; then
            if noctalia msg status | jq -e .locked > /dev/null; then
              touch "$marker"
            fi
            continue
          fi

          # An unreachable host has no sessions left either
          sessions=$(punktfunk-host ctl status --json | jq .data.active_sessions) || sessions=0
          if [ -e "$marker" ] && [ "$sessions" = 0 ]; then
            until noctalia msg session lock; do sleep 1; done
            rm "$marker"
          fi
        done
    '';
  };
in {
  imports = [inputs.punktfunk.nixosModules.default];

  options.optionalModules.nixos.punktfunk = {
    enable = mkEnableOption "Punktfunk, a desktop and game stream host";
    client.enable = mkEnableOption "the Punktfunk client";
  };

  config = mkMerge [
    (mkIf (cfg.enable || cfg.client.enable) {
      nix.settings = {
        substituters = ["https://nix.unom.io"];
        trusted-public-keys = ["punktfunk-cache-1:yhOJmHxzg6tzXpxSFzlYn6Pc6r0jHprsWqt8MZC654o="];
      };
    })

    (mkIf cfg.enable {
      services.punktfunk.host = {
        enable = true;
        # The default builds from our nixpkgs for Mesa's sake, which takes an hour; NVIDIA doesn't need it
        package = prebuilt.punktfunk-host;
        users = [vars.username];
        desktopSession = true;
        # Reached over Tailscale only
        openFirewall = false;
        # Would build a patched gamescope from source
        gamescopeHdr = false;
        settings.PUNKTFUNK_CLIPBOARD = "text";
      };

      # Upstream orders only the host after the session, which makes a cycle that drops the host
      systemd.user.services.punktfunk-web.after = ["graphical-session.target"];

      # Same login as Sunshine had
      age.secrets.punktfunk-password = {
        file = "${inputs.secrets}/sunshine.age";
        owner = vars.username;
        mode = "400";
      };

      # The console replaces the password with its hash; keeping that line keeps browsers signed in
      systemd.user.services.punktfunk-web-init.preStart = ''
        umask 077
        dir="$HOME/.config/punktfunk"
        mkdir -p "$dir"
        {
          printf "PUNKTFUNK_UI_PASSWORD='%s'\n" "$(cat ${config.age.secrets.punktfunk-password.path})"
          grep '^PUNKTFUNK_UI_PASSWORD_HASH=' "$dir/web-password" || true
        } > "$dir/web-password.new"
        mv "$dir/web-password.new" "$dir/web-password"
      '';

      # Unlocking remotely would otherwise leave the desk unlocked after disconnecting
      systemd.user.services.punktfunk-relock = {
        description = "Lock the session again after a Punktfunk stream that started locked";
        wantedBy = ["graphical-session.target"];
        partOf = ["graphical-session.target"];
        after = [
          "graphical-session.target"
          "punktfunk-host.service"
        ];
        serviceConfig = {
          ExecStart = getExe relock;
          Restart = "always";
          RestartSec = 5;
        };
      };
    })

    (mkIf cfg.client.enable {
      services.punktfunk.client = {
        enable = true;
        # Loads the system's Mesa, which needs a glibc at least as new as its own
        package =
          mkIf (versionAtLeast inputs.punktfunk.inputs.nixpkgs.legacyPackages.${system}.glibc.version pkgs.glibc.version)
          prebuilt.punktfunk-client;
      };
    })
  ];
}
