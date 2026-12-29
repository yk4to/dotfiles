{
  inputs,
  system,
  ...
}: {
  programs.codex = {
    enable = true;
    package = inputs.llm-agents.packages.${system}.codex;
    enableMcpIntegration = true;

    context = ./AGENTS.md;

    # Codex writes to config.toml too
    mutableSettings = true;

    # Both are needed: the reviewer only sees requests the policy lets Codex make
    settings = {
      approval_policy = "on-request";
      approvals_reviewer = "auto_review";
    };
  };
}
