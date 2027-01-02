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
        # KTC M27P6
        connector = "DP-2";
        resolution = {
          width = 3840;
          height = 2160;
        };
        refreshRate = 160;
        hdr = "on";
        inch = 27;
      }
    ];
    wakeOnLan.macs = [
      "a8:a1:59:3b:67:c9" # enp4s0 (wired, not connected yet)
      "fc:b3:aa:c2:3c:fb" # wlp5s0 (Wi-Fi)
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
    system = "aarch64-darwin";
    darwinStateVersion = 5;
    stateVersion = "23.11";
  };
}
