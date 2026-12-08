{
  config,
  lib,
  pkgs,
  ...
}: let
  claudeDir = "${config.home.homeDirectory}/.claude";
  # Keeps its own login, history and memory; shared config is linked from ~/.claude.
  univDir = ".claude-univ";

  sharedPaths = [
    "CLAUDE.md"
    "hooks"
    "themes"
    "skills/claude-code-home-manager"
    "skills/codex"
    "skills/rex"
  ];
in {
  home.file = lib.listToAttrs (map (path:
    lib.nameValuePair "${univDir}/${path}" {
      source = config.lib.file.mkOutOfStoreSymlink "${claudeDir}/${path}";
    })
  sharedPaths);

  home.packages = [
    # Read the personal settings.json instead of linking it, so Claude Code never writes through a link.
    (pkgs.writeShellScriptBin "claude-univ" ''
      CLAUDE_CONFIG_DIR="$HOME/${univDir}" exec ${lib.getExe config.programs.claude-code.finalPackage} \
        --settings ${lib.escapeShellArg "${claudeDir}/settings.json"} "$@"
    '')
  ];
}
