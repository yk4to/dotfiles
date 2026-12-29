{
  inputs,
  isDarwin,
  lib,
  ...
}: {
  imports = [inputs.mcp-servers-nix.homeManagerModules.default];

  programs.mcp.enable = true;

  mcp-servers.settings.servers = lib.optionalAttrs isDarwin {
    simplemoney = {
      command = "/Applications/Simple Money.app/Contents/MacOS/simplemoney";
      args = ["mcp-server"];
    };
  };
}
