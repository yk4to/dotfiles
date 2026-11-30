{
  lib,
  isDarwin,
  otherMachineNames,
  vars,
  ...
}: let
  machineSshSettings = lib.genAttrs otherMachineNames (name: {
    # Use the machine name as the MagicDNS hostname on Tailscale.
    HostName = name;
    User = vars.username;
  });
in {
  programs.ssh = {
    enable = true;

    # Keep Home Manager from reintroducing the legacy default Host * block.
    # This option will become deprecated in the future.
    enableDefaultConfig = false;

    # Untracked hosts that must stay out of this public repo, plus Orbstack on macOS
    includes = ["~/.ssh/config.local"] ++ lib.optional isDarwin "~/.orbstack/ssh/config";

    settings =
      machineSshSettings
      // {
        # Hosts outside this flake may lack xterm-ghostty terminfo
        "* ${lib.concatMapStringsSep " " (name: "!${name}") otherMachineNames}" = {
          SetEnv.TERM = "xterm-256color";
        };
      };
  };
}
