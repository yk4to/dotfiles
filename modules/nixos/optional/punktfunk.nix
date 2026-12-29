{
  config,
  inputs,
  lib,
  system,
  vars,
  ...
}:
with lib;
let
  cfg = config.optionalModules.nixos.punktfunk;
in {
  imports = [inputs.punktfunk.nixosModules.default];

  options.optionalModules.nixos.punktfunk = {
    enable = mkEnableOption "Punktfunk, a desktop and game stream host";
  };

  config = mkIf cfg.enable {
    nix.settings = {
      substituters = ["https://nix.unom.io"];
      trusted-public-keys = ["punktfunk-cache-1:yhOJmHxzg6tzXpxSFzlYn6Pc6r0jHprsWqt8MZC654o="];
    };

    services.punktfunk.host = {
      enable = true;
      # The default builds from our nixpkgs for Mesa's sake, which takes an hour; NVIDIA doesn't need it
      package = inputs.punktfunk.packages.${system}.punktfunk-host;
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
  };
}
