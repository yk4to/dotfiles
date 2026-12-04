{
  config,
  lib,
  ...
}: {
  # Personal Rex server for the Mac and iOS apps to reach over ssh; lingering is in modules/nixos/rex.nix.
  services.rex.enable = true;

  # Rex does not watch the file; reload a running server without starting a new one.
  xdg.configFile."rex/init.lua".onChange = ''
    run ${lib.getExe config.programs.rex.package} --autostart=false config reload || true
  '';
}
