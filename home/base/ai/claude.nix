{
  config,
  inputs,
  lib,
  pkgs,
  system,
  ...
}: let
  theme = "catppuccin-${config.catppuccin.flavor}";

  statusLine = pkgs.writeShellApplication {
    name = "claude-statusline";
    runtimeInputs = [pkgs.jq];
    text = ''
      # Name the account after its config directory, such as univ for ~/.claude-univ.
      account=""
      if [ -n "''${CLAUDE_CONFIG_DIR:-}" ] && [ "$(basename "$CLAUDE_CONFIG_DIR")" != .claude ]; then
        account=$(basename "$CLAUDE_CONFIG_DIR")
        account=''${account#.claude-}
      fi
      jq -r --arg account "$account" -f ${./statusline.jq}
    '';
  };
in {
  programs.claude-code = {
    enable = true;
    package = inputs.llm-agents.packages.${system}.claude-code;
    enableMcpIntegration = true;
    plugins.codex = "${inputs.codex-plugin-cc}/plugins/codex";

    # Instructions shared with Codex (codex.nix)
    context = ./AGENTS.md;

    # Claude Code writes to settings.json too
    mutableSettings = true;
    settings = {
      theme = "custom:${theme}";
      statusLine = {
        type = "command";
        command = lib.getExe statusLine;
      };
    };
  };

  home.file.".claude/themes/${theme}.json".source = "${inputs.catppuccin-claude-code}/themes/${theme}.json";
}
