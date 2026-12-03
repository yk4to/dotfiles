{inputs, ...}: {
  imports = [inputs.symbolic-hotkeys.darwinModules.default];

  symbolicHotKeys = {
    # Freed for Tinycast
    spotlight = {
      showSpotlightSearch = false;
      showFinderSearchWindow = false;
    };

    # Freed for CleanShot X
    screenshots = {
      savePictureOfScreenAsAFile = false;
      copyPictureOfScreenToTheClipboard = false;
      savePictureOfSelectedAreaAsAFile = false;
      copyPictureOfSelectedAreaToTheClipboard = false;
      screenshotAndRecordingOptions = false;
    };

    # Rectangle-style bindings
    windows = {
      fill = "ctrl+opt+return";
      center = "ctrl+opt+c";
      tileLeftHalf = "ctrl+opt+left";
      tileRightHalf = "ctrl+opt+right";
      tileTopHalf = "ctrl+opt+up";
      tileBottomHalf = "ctrl+opt+down";
      tileTopLeftQuarter = "ctrl+opt+u";
      tileTopRightQuarter = "ctrl+opt+i";
      tileBottomLeftQuarter = "ctrl+opt+j";
      tileBottomRightQuarter = "ctrl+opt+k";
    };
  };
}
