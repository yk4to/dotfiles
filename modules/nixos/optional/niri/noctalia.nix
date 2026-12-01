{
  lib,
  config,
  inputs,
  ...
}: {
  imports = [inputs.noctalia.nixosModules.default];

  config = lib.mkIf config.optionalModules.nixos.niri.enable {
    # Only for the services Noctalia uses; Home Manager installs and runs it.
    # power-profiles-daemon also keeps nixos-hardware from enabling TLP.
    programs.noctalia = {
      enable = true;
      package = null;
      recommendedServices.enable = true;
    };
  };
}
