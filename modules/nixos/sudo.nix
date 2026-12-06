{
  config,
  lib,
  pkgs,
  ...
}: let
  # Reports sudo's password prompt to the terminal with OSC 7501 (program status),
  # so terminals that support it (Rex, iTerm2, ...) show it as waiting for auth,
  # and clears it once authentication ends.
  # ref: https://www.superlogical.com/rex/docs/build/program-status
  programStatus = pkgs.writeShellScript "sudo-program-status" ''
    case "$1" in
      blocked) seq='\033]7501;state=blocked:kind=auth:app=sudo:id=sudo\007\007' ;;
      clear) seq='\033]7501;state=clear:id=sudo\007' ;;
      *) exit 0 ;;
    esac

    # PAM_TTY when sudo sets it, otherwise sudo's controlling terminal
    tty="''${PAM_TTY:-}"
    case "$tty" in
      /dev/pts/*) ;;
      pts/*) tty="/dev/$tty" ;;
      *) tty="/dev/$(${pkgs.procps}/bin/ps -o tty= -p "$PPID")"; tty="''${tty// /}" ;;
    esac

    # Any terminal emulator (local or over ssh) is a pseudo-terminal; this skips only the
    # Linux virtual console and serial lines, where no terminal app would read it
    case "$tty" in
      /dev/pts/[0-9]*) [ -w "$tty" ] && printf "$seq" > "$tty" ;;
    esac
    exit 0
  '';

  rule = order: type: arg: {
    inherit order;
    control = "optional";
    modulePath = "${config.security.pam.package}/lib/security/pam_exec.so";
    args = ["quiet" "type=${type}" "${programStatus}" arg];
  };
in {
  security.sudo-rs = {
    enable = true;
    # follow NixOS-WSL, which disables the password requirement via security.sudo
    wheelNeedsPassword = config.security.sudo.wheelNeedsPassword;
  };

  security.pam.services = lib.genAttrs ["sudo" "sudo-i"] (_: {
    rules = {
      # auth runs only when sudo will ask for a password (not with a cached credential or NOPASSWD)
      auth.program-status-blocked = rule (config.security.pam.services.sudo.rules.auth.unix.order - 100) "auth" "blocked";
      # reached only when the password was wrong, as pam_unix is sufficient
      auth.program-status-failed = rule (config.security.pam.services.sudo.rules.auth.deny.order - 100) "auth" "clear";
      # authenticated: clear before the command runs
      session.program-status-clear = rule 12900 "open_session" "clear";
    };
  });
}
