{
  inputs,
  system,
  lib,
  ...
}: let
  herdr = inputs.llm-agents.packages.${system}.herdr;
in {
  home.packages = [herdr];

  home.activation.herdrIntegrations = lib.hm.dag.entryAfter ["writeBoundary"] ''
    run ${herdr}/bin/herdr integration install claude || true
    run ${herdr}/bin/herdr integration install codex || true
  '';
}
