{
  pkgs,
  mylib,
  ...
}: let
  fonts = mylib.fonts;
in {
  # macOS has its own UI and CJK fonts; install only the terminal and editor ones.
  fonts.packages = fonts.packages pkgs (fonts.terminal ++ [fonts.editor]);
}
