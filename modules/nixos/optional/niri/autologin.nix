{
  config,
  lib,
  pkgs,
  vars,
  ...
}:
with lib; let
  cfg = config.optionalModules.nixos.niri;

  # Marks the autologin session, so a manual login isn't locked
  marker = "niri-autologin";

  noctalia = config.home-manager.users.${vars.username}.programs.noctalia.package;
  niri = config.programs.niri.package;

  autologinSession = pkgs.writeShellScript "niri-autologin-session" ''
    touch "$XDG_RUNTIME_DIR/${marker}"
    exec ${niri}/bin/niri-session
  '';

  lockSession = pkgs.writeShellScript "niri-autologin-lock" ''
    rm -f "$XDG_RUNTIME_DIR/${marker}"

    for _ in $(seq 120); do
      if ${noctalia}/bin/noctalia msg session lock; then
        exit 0
      fi
      sleep 0.5
    done

    # Never leave it unlocked
    echo "Noctalia did not come up, logging out" >&2
    ${niri}/bin/niri msg action quit --skip-confirmation
    exit 1
  '';
in {
  options.optionalModules.nixos.niri = {
    autoLogin = mkEnableOption "logging in on boot and locking the session right away, so it can be unlocked remotely";
  };

  config = mkIf (cfg.enable && cfg.autoLogin) {
    # Runs once per boot; to rerun, delete /run/greetd.run and restart greetd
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
