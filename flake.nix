{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    flake-utils.url = "github:numtide/flake-utils";
    import-tree.url = "github:denful/import-tree";

    nixos-hardware.url = "github:NixOS/nixos-hardware/master";

    nix-darwin = {
      url = "github:nix-darwin/nix-darwin";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixos-wsl.url = "github:nix-community/NixOS-WSL";

    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };

    nixvim.url = "github:nix-community/nixvim";

    catppuccin.url = "github:catppuccin/nix";

    # Not following nixpkgs, and tracking the `cachix` branch, to hit noctalia.cachix.org.
    noctalia.url = "github:noctalia-dev/noctalia/cachix";

    # niri with extra window rules and virtual outputs (see the fork's README), built with the nixpkgs recipe.
    niri-src = {
      url = "github:yk4to/niri?ref=integration";
      flake = false;
    };

    waylift = {
      url = "github:yk4to/waylift";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Not following nixpkgs, to hit nix.unom.io.
    punktfunk.url = "github:punktfunk/punktfunk/nix-stable";

    pods = {
      url = "github:superultrainc/pods";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    llm-agents.url = "github:numtide/llm-agents.nix";

    codex-plugin-cc = {
      url = "github:openai/codex-plugin-cc";
      flake = false;
    };

    catppuccin-claude-code = {
      url = "github:vishwajitsarnobat/catppuccin-claude-code";
      flake = false;
    };

    mcp-servers-nix = {
      url = "github:natsukium/mcp-servers-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-vscode-extensions = {
      url = "github:nix-community/nix-vscode-extensions";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-hazkey = {
      url = "github:aster-void/nix-hazkey";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-inkdrop.url = "github:yk4to/nix-inkdrop";

    nur.url = "github:nix-community/nur";

    agenix = {
      url = "github:ryantm/agenix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    secrets = {
      url = "github:yk4to/nix-secrets";
      flake = false;
    };

    private-assets = {
      url = "github:yk4to/private-assets/main";
      flake = false;
    };

    lanzaboote = {
      url = "github:nix-community/lanzaboote/v1.0.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-homebrew.url = "github:zhaofengli-wip/nix-homebrew";
    homebrew-core = {
      url = "github:homebrew/homebrew-core";
      flake = false;
    };
    homebrew-cask = {
      url = "github:homebrew/homebrew-cask";
      flake = false;
    };

    darwin-custom-icons.url = "github:ryanccn/nix-darwin-custom-icons";

    symbolic-hotkeys = {
      url = "github:yk4to/symbolic-hotkeys.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    rex = {
      url = "https://pkgs.superlogical.com/rex/nix/stable.tar.gz";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = inputs: let
    hosts = import ./hosts inputs;
  in
    {
      nixosConfigurations = hosts.nixos;
      darwinConfigurations = hosts.darwin;
    }
    // inputs.flake-utils.lib.eachDefaultSystem (system: let
      pkgs = import inputs.nixpkgs {inherit system;};
      inherit (inputs.nixpkgs) lib;

      hostsForSystem = hostConfigs:
        lib.filterAttrs (_: host: host.pkgs.stdenv.hostPlatform.system == system) hostConfigs;

      mkDarwinChecks = hostConfigs:
        lib.mapAttrs (_: host: host.system) (hostsForSystem hostConfigs);
      mkNixosChecks = hostConfigs:
        lib.mapAttrs (_: host: host.config.system.build.toplevel) (hostsForSystem hostConfigs);
    in {
      formatter = pkgs.alejandra;
      checks =
        if pkgs.stdenv.isDarwin
        then mkDarwinChecks hosts.darwin
        else mkNixosChecks hosts.nixos;
    });
}
