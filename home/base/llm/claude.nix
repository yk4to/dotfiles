{
  config,
  inputs,
  system,
  ...
}: let
  theme = "catppuccin-${config.catppuccin.flavor}";
in {
  home.packages = [inputs.llm-agents.packages.${system}.claude-code];

  programs.claude-code = {
    enable = true;
    # Installed from llm-agents above.
    package = null;

    # The MCP servers from home/base/mcp.nix, delivered through an isolated
    # personal-plugin directory (~/.claude/skills/claude-code-home-manager).
    enableMcpIntegration = true;

    # Merge the settings below into ~/.claude/settings.json on activation instead of
    # replacing it with a read-only link: Claude Code (/theme, /model, plugin installs)
    # and herdr's integration (home/base/llm/herdr.nix) write to it as well. Declared
    # keys win on every switch; everything else in the file is kept.
    mutableSettings = true;

    settings.theme = "custom:${theme}";
  };

  # Catppuccin for Claude Code's own UI, in the flavor set in home/base/catppuccin.nix.
  home.file.".claude/themes/${theme}.json".source = "${inputs.catppuccin-claude-code}/themes/${theme}.json";
}
