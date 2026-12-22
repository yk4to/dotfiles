{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
with lib;
let
  cfg = config.optionalModules.nixos.githubRunners;
  user = "gh-runner";
  # Fixed so nftables can match it: the ruleset check runs in the build sandbox, which has no such user.
  uid = 900;
  home = "/var/lib/${user}";
  cacheRoot = "${home}/cache";
  names = genList (i: "gh-runner-${toString (i + 1)}") cfg.count;

  # The PAT stays on the host: the container gets only a one-hour registration token.
  fetchRegistrationToken = pkgs.writeShellApplication {
    name = "gh-runner-registration-token";
    runtimeInputs = [pkgs.curl pkgs.jq];
    text = ''
      out="$1"
      token=$(curl --fail-with-body --silent --show-error -X POST \
        -H @<(printf 'Authorization: Bearer %s\n' "$(< ${config.age.secrets.github-runner-token.path})") \
        -H "Accept: application/vnd.github+json" \
        "https://api.github.com/repos/${cfg.repository}/actions/runners/registration-token" \
        | jq -er .token)
      umask 077
      printf 'RUNNER_TOKEN=%s\n' "$token" > "$out"
    '';
  };

  # Runs inside the Ubuntu image, so it can't use Nix's bash.
  entrypoint = pkgs.writeText "gh-runner-entrypoint.sh" ''
    set -euo pipefail
    cd /home/runner
    # --replace takes over the registration a killed container left behind.
    ./config.sh --unattended --ephemeral --disableupdate --replace \
      --url "https://github.com/$RUNNER_REPOSITORY" \
      --token "$RUNNER_TOKEN" \
      --name "$RUNNER_NAME" \
      --labels "$RUNNER_LABELS" \
      --work _work
    unset RUNNER_TOKEN
    exec ./run.sh
  '';

  mkContainer = name: {
    # GitHub stops sending jobs to runners that fall far behind; Renovate bumps this.
    image = "ghcr.io/actions/actions-runner:2.339.1";
    podman.user = user;
    entrypoint = "/bin/bash";
    cmd = ["/entrypoint.sh"];
    environment = {
      RUNNER_REPOSITORY = cfg.repository;
      RUNNER_NAME = "${config.networking.hostName}-${removePrefix "gh-runner-" name}";
      RUNNER_LABELS = concatStringsSep "," cfg.labels;
      # Per-runner caches that outlive the throwaway container
      RUNNER_LOCAL_CACHE = "/cache";
      RUNNER_TOOL_CACHE = "/cache/toolcache";
      npm_config_cache = "/cache/npm";
      PIP_CACHE_DIR = "/cache/pip";
    };
    environmentFiles = ["/run/${name}/registration.env"];
    volumes = [
      "${entrypoint}:/entrypoint.sh:ro"
      "${cacheRoot}/${name}:/cache"
    ];
    extraOptions = [
      # The image's `runner` user owns the host-side cache directory.
      "--userns=keep-id:uid=1001,gid=1001"
      "--cpus=${toString cfg.cpus}"
      "--memory=${cfg.memory}"
      "--pids-limit=4096"
    ];
  };
in {
  options.optionalModules.nixos.githubRunners = {
    enable = mkEnableOption "ephemeral GitHub Actions runners in rootless Podman";

    repository = mkOption {
      type = types.str;
      example = "owner/repo";
      description = "Repository the runners register to.";
    };

    count = mkOption {
      type = types.ints.positive;
      default = 3;
    };

    labels = mkOption {
      type = types.listOf types.str;
      default = [config.networking.hostName];
      description = "Labels besides the default self-hosted, Linux and architecture ones.";
    };

    cpus = mkOption {
      type = types.number;
      default = 2;
    };

    memory = mkOption {
      type = types.str;
      default = "7g";
    };
  };

  config = mkIf cfg.enable {
    # Fine-grained PAT with Administration: read and write on the repository
    age.secrets.github-runner-token = {
      file = "${inputs.secrets}/github-runner-token.age";
      owner = user;
      mode = "400";
    };

    users.groups.${user}.gid = uid;
    users.users.${user} = {
      isSystemUser = true;
      inherit uid;
      group = user;
      inherit home;
      createHome = true;
      # Rootless Podman needs a user manager and subordinate IDs.
      linger = true;
      autoSubUidGidRange = true;
    };

    systemd.tmpfiles.rules =
      ["d ${cacheRoot} 0700 ${user} ${user} - -"]
      ++ map (name: "d ${cacheRoot}/${name} 0700 ${user} ${user} - -") names;

    virtualisation.podman.enable = true;
    virtualisation.oci-containers = {
      backend = "podman";
      containers = genAttrs names mkContainer;
    };

    systemd.services =
      genAttrs (map (name: "podman-${name}") names) (service: let
        name = removePrefix "podman-" service;
      in {
        serviceConfig = {
          ExecStartPre = ["${getExe fetchRegistrationToken} /run/${name}/registration.env"];
          # An ephemeral runner exits cleanly after each job; start a fresh container.
          Restart = mkForce "always";
          RestartSec = 5;
        };
      })
      // {
        # Partly deleted tool or Next caches break builds, so those go whole or not at all.
        gh-runner-cleanup = {
          path = [config.virtualisation.podman.package pkgs.findutils];
          serviceConfig = {
            Type = "oneshot";
            User = user;
          };
          script = ''
            podman image prune --all --force
            find ${cacheRoot}/*/npm ${cacheRoot}/*/pip -type f -atime +14 -delete 2>/dev/null || true
            rm -rf ${cacheRoot}/*/next
          '';
        };
      };

    # Jobs run code from pull requests: keep them off the tailnet, the VCN, instance metadata and host services.
    networking.nftables.tables.gh-runner = {
      family = "inet";
      content = ''
        chain output {
          type filter hook output priority filter; policy accept;
          meta skuid != ${toString uid} accept
          # Name resolution goes through MagicDNS.
          ip daddr 100.100.100.100 meta l4proto { tcp, udp } th dport 53 accept
          ip6 daddr fd7a:115c:a1e0::53 meta l4proto { tcp, udp } th dport 53 accept
          ip daddr { 10.0.0.0/8, 100.64.0.0/10, 127.0.0.0/8, 169.254.0.0/16, 172.16.0.0/12, 192.168.0.0/16 } reject
          ip6 daddr { ::1, fc00::/7, fe80::/10 } reject
        }
      '';
    };

    systemd.timers.gh-runner-cleanup = {
      wantedBy = ["timers.target"];
      timerConfig = {
        OnCalendar = "weekly";
        Persistent = true;
      };
    };
  };
}
