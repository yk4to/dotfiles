{
  inputs,
  isDarwin,
  system,
  lib,
  ...
}: let
  simplemoneyServer = {
    command = "/Applications/Simple Money.app/Contents/MacOS/simplemoney";
    args = ["mcp-server"];
  };
  codex = inputs.llm-agents.packages.${system}.codex;
in {
  imports = [inputs.mcp-servers-nix.homeManagerModules.default];

  programs.mcp.enable = true;

  mcp-servers.settings.servers = lib.optionalAttrs isDarwin {
    simplemoney = simplemoneyServer;
  };

  # enableMcpIntegration would replace config.toml; `codex mcp add` upserts only its table
  home.activation.codexMcpIntegration = lib.mkIf isDarwin (
    lib.hm.dag.entryAfter ["writeBoundary"] ''
      run ${codex}/bin/codex mcp add simplemoney -- ${lib.escapeShellArg simplemoneyServer.command} ${lib.concatMapStringsSep " " lib.escapeShellArg simplemoneyServer.args} || true
    ''
  );
}
