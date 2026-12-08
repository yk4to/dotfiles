{lib}: let
  # Round to the nearest integer, for settings that only take whole numbers.
  round = x: builtins.floor (x + 0.5);
in {
  display = import ./display.nix {inherit lib round;};
  fonts = import ./fonts.nix {inherit lib;};

  inherit round;
}
