{
  config,
  lib,
  pkgs,
  vars,
  ...
}:
with lib; let
  cfg = config.optionalModules.nixos.niri;

  # Left in XDG_RUNTIME_DIR by the autologin session, so only that session gets locked
  marker = "niri-autologin";

  noctalia = config.home-manager.users.${vars.username}.programs.noctalia.package;
  niri = config.programs.niri.package;

  autologinSession = pkgs.writeShellScript "niri-autologin-session" ''
    touch "$XDG_RUNTIME_DIR/${marker}"
    exec ${niri}/bin/niri-session
  '';

  lockSession = pkgs.writeShellScript "niri-autologin-lock" ''
    rm -f "$XDG_RUNTIME_DIR/${marker}"

    # Noctalia starts alongside this unit, so wait for it to accept commands
    for _ in $(seq 120); do
      if ${noctalia}/bin/noctalia msg session lock; then
        exit 0
      fi
      sleep 0.5
    done

    # Never leave the autologin session unlocked; log out back to the greeter instead
    echo "Noctalia did not come up, logging out" >&2
    ${niri}/bin/niri msg action quit --skip-confirmation
    exit 1
  '';
in {
  options.optionalModules.nixos.niri = {
    autoLogin = mkEnableOption "logging in on boot and locking the session right away, so it can be unlocked remotely";
  };

  config = mkIf (cfg.enable && cfg.autoLogin) {
    # greetd runs this only once per boot, tracked by /run/greetd.run; logging out shows
    # the greeter as usual. To log in again remotely, delete that file and restart greetd.
    services.greetd.settings.initial_session = {
      user = vars.username;
      command = "${autologinSession}";
    };

    systemd.user.services.niri-autologin-lock = {
      description = "Lock the niri session started by greetd's autologin";
      wantedBy = ["graphical-session.target"];
      partOf = ["graphical-session.target"];
      after = ["graphical-session.target"];
      unitConfig.ConditionPathExists = "%t/${marker}";
      serviceConfig = {
        Type = "oneshot";
        ExecStart = "${lockSession}";
      };
    };
  };
}
