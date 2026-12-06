{
  config,
  lib,
  pkgs,
  ...
}:
with lib; let
  cfg = config.optionalModules.linux.niri;

  noctalia = cmd:
    [
      "noctalia"
      "msg"
    ]
    ++ (splitString " " cmd);
in {
  config = mkIf cfg.enable {
    wayland.windowManager.niri.settings = {
      binds = {
        "Mod+Shift+Slash".show-hotkey-overlay = {};

        # Escape hatch when an app (e.g. Moonlight) grabs all shortcuts.
        "Mod+Escape" = {
          _props.allow-inhibiting = false;
          toggle-keyboard-shortcuts-inhibit = {};
        };

        "Mod+Shift+E".quit = {};
        "Ctrl+Alt+Delete".quit = {};
        "Mod+Alt+L".spawn = noctalia "session lock";

        "Mod+W" = {
          _props.repeat = false;
          close-window = {};
        };

        "Mod+Left".focus-column-left = {};
        "Mod+Down".focus-window-or-workspace-down = {};
        "Mod+Up".focus-window-or-workspace-up = {};
        "Mod+Right".focus-column-right = {};

        "Mod+Ctrl+Left".move-column-left = {};
        "Mod+Ctrl+Down".move-window-down-or-to-workspace-down = {};
        "Mod+Ctrl+Up".move-window-up-or-to-workspace-up = {};
        "Mod+Ctrl+Right".move-column-right = {};

        "Mod+BracketLeft".consume-or-expel-window-left = {};
        "Mod+BracketRight".consume-or-expel-window-right = {};

        "Mod+WheelScrollDown" = {
          _props.cooldown-ms = 150;
          focus-workspace-down = {};
        };
        "Mod+WheelScrollUp" = {
          _props.cooldown-ms = 150;
          focus-workspace-up = {};
        };
        "Mod+Ctrl+WheelScrollDown" = {
          _props.cooldown-ms = 150;
          move-column-to-workspace-down = {};
        };
        "Mod+Ctrl+WheelScrollUp" = {
          _props.cooldown-ms = 150;
          move-column-to-workspace-up = {};
        };
        "Mod+WheelScrollRight".focus-column-right = {};
        "Mod+WheelScrollLeft".focus-column-left = {};
        "Mod+Ctrl+WheelScrollRight".move-column-right = {};
        "Mod+Ctrl+WheelScrollLeft".move-column-left = {};
        "Mod+Shift+WheelScrollDown".focus-column-right = {};
        "Mod+Shift+WheelScrollUp".focus-column-left = {};
        "Mod+Ctrl+Shift+WheelScrollDown".move-column-right = {};
        "Mod+Ctrl+Shift+WheelScrollUp".move-column-left = {};

        "Mod+1".focus-workspace = 1;
        "Mod+2".focus-workspace = 2;
        "Mod+3".focus-workspace = 3;
        "Mod+4".focus-workspace = 4;
        "Mod+5".focus-workspace = 5;
        "Mod+6".focus-workspace = 6;
        "Mod+7".focus-workspace = 7;
        "Mod+8".focus-workspace = 8;
        "Mod+9".focus-workspace = 9;
        "Mod+Ctrl+1".move-column-to-workspace = 1;
        "Mod+Ctrl+2".move-column-to-workspace = 2;
        "Mod+Ctrl+3".move-column-to-workspace = 3;
        "Mod+Ctrl+4".move-column-to-workspace = 4;
        "Mod+Ctrl+5".move-column-to-workspace = 5;
        "Mod+Ctrl+6".move-column-to-workspace = 6;
        "Mod+Ctrl+7".move-column-to-workspace = 7;
        "Mod+Ctrl+8".move-column-to-workspace = 8;
        "Mod+Ctrl+9".move-column-to-workspace = 9;

        "Mod+O" = {
          _props.repeat = false;
          toggle-overview = {};
        };

        "Mod+R".switch-preset-column-width = {};
        "Mod+F".maximize-column = {};
        "Mod+Shift+F".fullscreen-window = {};
        "Mod+C".center-column = {};

        "Mod+Minus".set-column-width = "-10%";
        "Mod+Equal".set-column-width = "+10%";

        "Mod+Shift+Minus".set-window-height = "-10%";
        "Mod+Shift+Equal".set-window-height = "+10%";

        "Mod+V".toggle-window-floating = {};
        "Mod+Shift+V".switch-focus-between-floating-and-tiling = {};

        "Mod+Space".spawn = noctalia "panel-toggle launcher";
        "Mod+S".spawn = noctalia "panel-toggle control-center";
        "Mod+Comma".spawn = noctalia "settings-toggle";

        # macOS' screenshot shortcuts.
        "Mod+Shift+3".spawn = noctalia "screenshot-fullscreen";
        "Mod+Shift+4".spawn = noctalia "screenshot-region --annotate";
        # Click a window to capture it. niri captures it, as Noctalia's window capture
        # needs a protocol niri lacks; the file is named like Noctalia's screenshots.
        "Mod+Shift+5".spawn-sh = ''id=$(niri msg --json pick-window | ${getExe pkgs.jq} -r ".id // empty") && [ -n "$id" ] && niri msg action screenshot-window --id "$id" --path "$HOME/Pictures/screenshot_$(date +%Y%m%d_%H%M%S)-window.png"'';

        "XF86AudioPlay".spawn = noctalia "media toggle";
        "XF86AudioStop".spawn = noctalia "media stop";
        "XF86AudioPrev".spawn = noctalia "media previous";
        "XF86AudioNext".spawn = noctalia "media next";
        "XF86AudioMicMute".spawn = noctalia "mic-mute";

        "XF86AudioLowerVolume".spawn = noctalia "volume-down";
        "XF86AudioRaiseVolume".spawn = noctalia "volume-up";
        "XF86AudioMute".spawn = noctalia "volume-mute";
        "XF86MonBrightnessUp".spawn = noctalia "brightness-up";
        "XF86MonBrightnessDown".spawn = noctalia "brightness-down";
      };
    };
  };
}
