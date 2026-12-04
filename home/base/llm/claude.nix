{
  config,
  inputs,
  system,
  ...
}: let
  theme = "catppuccin-${config.catppuccin.flavor}";
in {
  home.packages = [inputs.llm-agents.packages.${system}.claude-code];

  # Catppuccin for Claude Code's own UI, in the flavor set in home/base/catppuccin.nix.
  # Select it with "theme": "custom:catppuccin-<flavor>" in ~/.claude/settings.json,
  # which is not managed here, or with /theme.
  home.file.".claude/themes/${theme}.json".source = "${inputs.catppuccin-claude-code}/themes/${theme}.json";
}
