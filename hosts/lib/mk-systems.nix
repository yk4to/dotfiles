{
  inputs,
  lib,
  machines,
}: let
  mylib = import ../../lib {inherit lib;};
  vars = import ../../vars.nix;

  optionalImport = path:
    lib.optional (builtins.pathExists path) path;

  mkSystem = hostName: {system, ...} @ hostConfig: let
    # Picks the imports below, so pkgs.stdenv.hostPlatform can't stand in for it.
    isDarwin = hostConfig.platform.isDarwin;
    moduleName =
      if isDarwin
      then "darwinModules"
      else "nixosModules";

    hostDir = ../. + "/${hostName}";

    specialArgs = {
      inherit inputs vars system isDarwin hostName hostConfig machines mylib;
      # Names of the managed machines other than this one
      otherMachineNames = builtins.filter (name: name != hostName) (builtins.attrNames machines);
    };

    modules =
      [
        (inputs.import-tree ../../modules/base)
        (
          if isDarwin
          then (inputs.import-tree ../../modules/darwin)
          else (inputs.import-tree ../../modules/nixos)
        )
        inputs.home-manager.${moduleName}.home-manager
        {
          home-manager = {
            useGlobalPkgs = true;
            useUserPackages = true;

            users.${vars.username}.imports =
              [
                (inputs.import-tree ../../home/base)
                (
                  if isDarwin
                  then (inputs.import-tree ../../home/darwin)
                  else (inputs.import-tree ../../home/linux)
                )
              ]
              ++ optionalImport (hostDir + "/home.nix");

            extraSpecialArgs = specialArgs;
          };
        }
      ]
      ++ (
        if isDarwin
        then optionalImport (hostDir + "/darwin.nix")
        else optionalImport (hostDir + "/nixos.nix")
      );
  in
    (
      if isDarwin
      then inputs.nix-darwin.lib.darwinSystem
      else inputs.nixpkgs.lib.nixosSystem
    ) {
      inherit modules specialArgs;
    };
in
  lib.mapAttrs mkSystem
