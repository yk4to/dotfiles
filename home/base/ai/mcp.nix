{
  config,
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
  localServers = lib.filterAttrs (_: server: server.command != null) config.programs.mcp.servers;
in {
  imports = [inputs.mcp-servers-nix.homeManagerModules.default];

  programs.mcp.enable = true;

  mcp-servers.settings.servers = lib.optionalAttrs isDarwin {
    simplemoney = simplemoneyServer;
  };

  # enableMcpIntegration would replace config.toml; `codex mcp add` upserts only its table
  home.activation.codexMcpIntegration = lib.hm.dag.entryAfter ["writeBoundary"] (
    lib.concatStrings (lib.mapAttrsToList (name: server: ''
        run ${codex}/bin/codex mcp add ${lib.escapeShellArgs ([name "--" server.command] ++ server.args)} || true
      '')
      localServers)
  );
}
