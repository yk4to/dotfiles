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
      waylift = {
        enable = true;
        extraConfig = {
          # White in converted videos gets this bright; the 1015 that the monitor announces glares.
          peak = 420;
          middleGrey = 44;
          contrast = 25;
        };
      };
      gui-apps.enable = true;
    };
  };
}
