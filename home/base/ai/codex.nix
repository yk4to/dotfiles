{
  inputs,
  system,
  ...
}: {
  home.packages = [inputs.llm-agents.packages.${system}.codex];

  # Instructions shared with Claude Code (claude.nix)
  home.file.".codex/AGENTS.md".source = ./AGENTS.md;
}
