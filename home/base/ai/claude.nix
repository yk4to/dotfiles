{
  config,
  inputs,
  system,
  ...
}: let
  theme = "catppuccin-${config.catppuccin.flavor}";
in {
  programs.claude-code = {
    enable = true;
    package = inputs.llm-agents.packages.${system}.claude-code;
    enableMcpIntegration = true;

    # Claude Code and herdr write to settings.json too
    mutableSettings = true;
    settings.theme = "custom:${theme}";
  };

  home.file.".claude/themes/${theme}.json".source = "${inputs.catppuccin-claude-code}/themes/${theme}.json";
}
