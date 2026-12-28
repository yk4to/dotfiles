{
  inputs,
  system,
  ...
}: {
  programs.codex = {
    enable = true;
    package = inputs.llm-agents.packages.${system}.codex;
    enableMcpIntegration = true;

    # Instructions shared with Claude Code (claude.nix)
    context = ./AGENTS.md;

    # Codex writes to config.toml too
    mutableSettings = true;
  };
}
