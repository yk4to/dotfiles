inputs: let
  inherit (inputs.nixpkgs) lib;
  # Each machine's platform, in the form of pkgs.stdenv.hostPlatform
  machines = lib.mapAttrs (_: m: m // {platform = lib.systems.elaborate m.system;}) (import ./machines.nix);
  mkSystems = import ./lib/mk-systems.nix {
    inherit inputs lib machines;
  };
in {
  nixos = mkSystems (lib.filterAttrs (_: m: m.platform.isLinux) machines);
  darwin = mkSystems (lib.filterAttrs (_: m: m.platform.isDarwin) machines);
}
