{
  x13 = {
    system = "x86_64-linux";
    stateVersion = "25.05";
    displays = [
      {
        connector = "eDP-1";
        resolution = {
          width = 1920;
          height = 1080;
        };
        inch = 13.3;
        is_laptop = true;
      }
    ];
  };

  lucy = {
    system = "x86_64-linux";
    stateVersion = "26.05";
    displays = [
      {
        # Dell S2722QC
        connector = "HDMI-A-1";
        resolution = {
          width = 3840;
          height = 2160;
        };
        inch = 27;
      }
    ];
  };

  mate = {
    system = "x86_64-linux";
    stateVersion = "25.05";
  };

  lucy-wsl = {
    system = "x86_64-linux";
    stateVersion = "26.05";
  };

  kamino = {
    system = "aarch64-linux";
    stateVersion = "24.11";
  };

  yuta-mba = {
    # The name it was paired with in Sunshine
    moonlightName = "MacBook Air";
    displays = [
      {
        resolution = {
          width = 2560;
          height = 1664;
        };
        inch = 13.6;
        is_laptop = true;
      }
    ];
    system = "aarch64-darwin";
    darwinStateVersion = 5;
    stateVersion = "23.11";
  };
}
