{
  config,
  osConfig,
  mylib,
  hostConfig,
  lib,
  pkgs,
  ...
}:
with lib; let
  cfg = config.optionalModules.linux.niri;
  cursors = osConfig.catppuccin.cursors;
  displays = hostConfig.displays or [];
  mkNiriDisplayOutput = display: {
    output = {
      _args = [display.connector];
      scale = mylib.display.getScale display;
    };
  };
  # Floats Zen PiP windows that get their title after opening
  floatZenPip = pkgs.writers.writePython3Bin "niri-float-zen-pip" {
    flakeIgnore = ["E501"];
  } (builtins.readFile ./pip-floating.py);

  # GTK and Qt apps are sized around 11pt text, with paddings and icons to match.
  # Scaling their whole windows brings them to macOS proportions at its 13px text.
  toolkitScale = mylib.display.getToolkitScale mylib.display.gtkDefaultPt;

  # Web UIs (Electron, Chromium, Gecko) are already sized in CSS px like on macOS, and
  # scaling would shrink page content too, so they keep their size. They are detected
  # from the installed apps at build time (no import-from-derivation), and the rule is
  # pulled into the config with `include`.
  webEngineRule =
    pkgs.runCommand "niri-web-engine-rule.kdl" {
      profiles = [config.home.path osConfig.system.path];
    } ''
      ids=$(bash ${./web-engine-apps.sh} $profiles | sed 's/\./\\./g' | paste -sd '|')
      echo "// Apps built on a web engine, found by web-engine-apps.sh." > $out
      if [ -n "$ids" ]; then
        printf 'window-rule {\n    match app-id=r#"(?i)^(%s)$"#\n    scale-factor 1.0\n}\n' "$ids" >> $out
      fi
    '';
in {
  options.optionalModules.linux.niri = {
    enable = mkEnableOption "Niri window manager";
  };

  config = mkIf cfg.enable {
    # Ghostty is scaled by toolkitScale too (rule below); enlarge its font to cancel that out.
    optionalModules.base.ghostty.windowScale = toolkitScale;

    wayland.windowManager.niri = {
      enable = true;

      # Session units and portals are provided by the NixOS module (programs.niri).
      systemd.enable = false;
      portalPackage = null;

      settings = {
        environment = {
          NIXOS_OZONE_WL = "1";
          QT_QPA_PLATFORMTHEME = "gtk3";
        };

        cursor = {
          xcursor-theme = "catppuccin-${cursors.flavor}-${cursors.accent}-cursors";
          xcursor-size = mylib.display.cursorSize;
        };

        input.touchpad.tap = {};

        # Let windows pick their initial width instead of niri's default of 0.5.
        layout.default-column-width = {};

        gestures.hot-corners.off = {};

        blur = {
          passes = 2;
          offset = 3.0;
          noise = 0.03;
          saturation = 1.0;
        };

        _children =
          [
            {
              window-rule.background-effect = {
                blur = true;
                xray = false;
              };
            }
            {
              window-rule = {
                match._props = {
                  app-id = "^zen-beta$";
                  title = "^(Picture-in-Picture|ピクチャーインピクチャー)$";
                };
                open-floating = true;
              };
            }
            {
              window-rule = {
                match._props.app-id = "com.mitchellh.ghostty";
                draw-border-with-background = false;
              };
            }
            {
              # Shrink whole windows to macOS proportions, not just their text: GTK and Qt
              # apps keep their 11pt text, which lands at 13px, and their paddings shrink too.
              window-rule = {
                _children = [
                  # Remote desktop video would be resampled.
                  {exclude._props.app-id = ''^com\.moonlight_stream\.Moonlight$'';}
                  # Noctalia's windows are already shrunk by its own ui_scale.
                  {exclude._props.app-id = ''^dev\.noctalia\.'';}
                ];
                scale-factor = toolkitScale;
              };
            }
            # Must follow the rule above to override its scale-factor.
            # Zen's own UI text is set via ui.textScaleFactor instead.
            {include = "${webEngineRule}";}
          ]
          # [{ connector = "eDP-1"; resolution = { width = 1920; height = 1080; }; inch = 13.3; is_laptop = true; }] ->
          # output "eDP-1" { scale 1.304190; }
          ++ map mkNiriDisplayOutput displays;
      };
    };

    # A service rather than spawn-at-startup, which outlives niri and piles up on every login.
    systemd.user.services.niri-float-zen-pip = {
      Unit = {
        Description = "Float Zen picture-in-picture windows in niri";
        PartOf = ["graphical-session.target"];
        After = ["graphical-session.target"];
        ConditionEnvironment = "NIRI_SOCKET";
      };
      Service = {
        ExecStart = "${floatZenPip}/bin/niri-float-zen-pip";
        Restart = "on-failure";
        RestartSec = 1;
      };
      Install.WantedBy = ["graphical-session.target"];
    };
  };
}
