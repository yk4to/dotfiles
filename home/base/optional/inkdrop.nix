{
  config,
  lib,
  mylib,
  isDarwin,
  inputs,
  system,
  ...
}:
with lib;
let
  cfg = config.optionalModules.base.inkdrop;
in {
  imports = [
    inputs.nix-inkdrop.homeModules.default
  ];

  options.optionalModules.base.inkdrop = {
    enable = mkEnableOption "Inkdrop";
  };

  config = mkIf (cfg.enable) {
    programs.inkdrop = {
      enable = true;

      package =
        if isDarwin
        then null
        else inputs.nix-inkdrop.packages.${system}.inkdrop;

      theme = "catppuccin-${config.catppuccin.flavor}";

      plugins = [
        # Official plugins
        "math"

        # Community plugins
        "pretty-toc"

        # My plugins
        "emoji-picker"
        "power"
        "thumbnail-list"
      ];

      mcpServer.enable = true;

      extraConfig = {
        "*" = {
          core = {
            betaChannel = true;
            devMode = true;
          };
          editor = {
            fontFamily = mylib.fonts.css [mylib.fonts.editor.name "SFMono-Regular" "Consolas" "Liberation Mono" "Menlo" "Courier" "monospace"];
          };
          "thumbnail-list" = {
            showEmoji = true;
          };
        };
      };
    };
  };
}
