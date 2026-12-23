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
  # gh-runner-<pool>-<n>, each carrying its pool's settings
  runners = listToAttrs (concatLists (mapAttrsToList (pool: p:
      genList (i: let
        n = toString (i + 1);
      in
        nameValuePair "gh-runner-${pool}-${n}" (p // {runnerName = "${config.networking.hostName}-${pool}-${n}";}))
      p.count)
    cfg.pools));
  names = attrNames runners;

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

  # GitHub stops sending jobs to runners that fall far behind; Renovate bumps this.
  baseImage = "ghcr.io/actions/actions-runner:2.339.1";

  # The base image lacks the libraries headless Chromium needs (for benchmarks), and the runner user has no sudo.
  containerfile = pkgs.writeText "gh-runner.Containerfile" ''
    FROM ${baseImage}
    USER root
    RUN apt-get update \
      && apt-get install -y --no-install-recommends \
        libasound2t64 libatk-bridge2.0-0t64 libatk1.0-0t64 libatspi2.0-0t64 libcairo2 libcups2t64 \
        libdbus-1-3 libdrm2 libgbm1 libglib2.0-0t64 libnspr4 libnss3 libpango-1.0-0 libx11-6 libxcb1 \
        libxcomposite1 libxdamage1 libxext6 libxfixes3 libxkbcommon0 libxrandr2 \
        fonts-noto-cjk fonts-noto-color-emoji \
      && rm -rf /var/lib/apt/lists/*
    USER runner
  '';
  # Rebuilt when the base image or the Containerfile changes
  image = "localhost/gh-runner:${substring 0 12 (builtins.hashString "sha256" (builtins.readFile containerfile))}";

  # The runners start together, so only one of them builds.
  buildImage = pkgs.writeShellApplication {
    name = "gh-runner-build-image";
    runtimeInputs = [config.virtualisation.podman.package pkgs.util-linux];
    text = ''
      exec 9> "${home}/build-image.lock"
      flock 9
      podman image exists ${image} && exit 0
      # An empty build context: the home directory holds the shared caches.
      ctx=$(mktemp -d)
      trap 'rm -rf "$ctx"' EXIT
      podman build --pull=newer -t ${image} -f ${containerfile} "$ctx"
    '';
  };

  mkContainer = name: runner: {
    inherit image;
    pull = "never";
    podman.user = user;
    entrypoint = "/bin/bash";
    cmd = ["/entrypoint.sh"];
    environment = {
      RUNNER_REPOSITORY = cfg.repository;
      RUNNER_NAME = runner.runnerName;
      RUNNER_LABELS = concatStringsSep "," runner.labels;
      # Shared by the runners and outliving the throwaway containers
      RUNNER_TOOL_CACHE = "/cache/toolcache";
      npm_config_cache = "/cache/npm";
      PIP_CACHE_DIR = "/cache/pip";
    };
    environmentFiles = ["/run/${name}/registration.env"];
    volumes = [
      "${entrypoint}:/entrypoint.sh:ro"
      "${cacheRoot}:/cache"
    ];
    extraOptions = [
      # The image's `runner` user owns the host-side cache directory.
      "--userns=keep-id:uid=1001,gid=1001"
      "--memory=${runner.memory}"
      "--pids-limit=4096"
      # The boot volume writes slowly; checkouts and node_modules go to memory, charged to --memory.
      "--tmpfs=/home/runner/_work:rw,exec,size=6g,mode=1777"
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

    pools = mkOption {
      description = "Groups of identical runners; workflows pick one by its labels.";
      type = types.attrsOf (types.submodule {
        options = {
          count = mkOption {
            type = types.ints.positive;
            default = 1;
          };

          labels = mkOption {
            type = types.listOf types.str;
            description = "Labels besides the default self-hosted, Linux and architecture ones.";
          };

          memory = mkOption {
            type = types.str;
            default = "8g";
            description = "Memory limit, which also bounds the tmpfs workspace.";
          };
        };
      });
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

    systemd.tmpfiles.rules = ["d ${cacheRoot} 0700 ${user} ${user} - -"];

    virtualisation.podman.enable = true;
    virtualisation.oci-containers = {
      backend = "podman";
      containers = mapAttrs mkContainer runners;
    };

    systemd.services =
      genAttrs (map (name: "podman-${name}") names) (service: let
        name = removePrefix "podman-" service;
      in {
        serviceConfig = {
          ExecStartPre = [
            "${getExe buildImage}"
            "${getExe fetchRegistrationToken} /run/${name}/registration.env"
          ];
          # An ephemeral runner exits cleanly after each job; start a fresh container.
          Restart = mkForce "always";
          RestartSec = 5;
        };
      })
      // {
        # A partly deleted tool cache breaks setup-node and setup-python, so it is left alone.
        gh-runner-cleanup = {
          path = [config.virtualisation.podman.package pkgs.findutils];
          serviceConfig = {
            Type = "oneshot";
            User = user;
          };
          script = ''
            podman image prune --all --force
            find ${cacheRoot}/npm ${cacheRoot}/pip -type f -atime +14 -delete 2>/dev/null || true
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
