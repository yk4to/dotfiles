{
  optionalModules = {
    base = {
      ghostty = {
        enable = true;
        disableWindowDecoration = true;
      };
      inkdrop.enable = true;
      zen-browser.enable = true;
      # latex.enable = true;
      # platformio.enable = true;
      vscode = {
        enable = true;
        useGnomeLibsecret = true;
      };
    };
    linux = {
      niri = {
        enable = true;
        wallpaper = "checkmate.png";
      };
      gui-apps.enable = true;
    };
  };
}
