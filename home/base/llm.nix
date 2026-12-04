{
  inputs,
  system,
  lib,
  ...
}: let
  herdr = inputs.llm-agents.packages.${system}.herdr;
in {
  home.packages = with inputs.llm-agents.packages.${system}; [
    codex
    claude-code
    herdr
  ];

  # Catppuccin Mocha for Claude Code's own UI, selected with "theme": "custom:catppuccin-mocha"
  # in ~/.claude/settings.json (not managed here). Vendored from
  # vishwajitsarnobat/catppuccin-claude-code@8914c42 (MIT, see ./claude-themes/LICENSE).
  home.file.".claude/themes/catppuccin-mocha.json".source = ./claude-themes/catppuccin-mocha.json;

  home.activation.herdrIntegrations = lib.hm.dag.entryAfter ["writeBoundary"] ''
    run ${herdr}/bin/herdr integration install claude || true
    run ${herdr}/bin/herdr integration install codex || true
  '';
}
