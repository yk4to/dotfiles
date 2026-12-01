{lib}: let
  # Round to the nearest integer, for settings that only take whole numbers.
  round = x: builtins.floor (x + 0.5);
in {
  display = import ./display.nix {inherit lib round;};

  inherit round;
}
