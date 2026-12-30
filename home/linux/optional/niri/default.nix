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
    output =
      {
        _args = [display.connector];
        scale = mylib.display.getScale display;
      }
      # niri defaults to the preferred mode, which is only 60 Hz on some monitors.
      // optionalAttrs (display ? refreshRate) {
        mode = with display; "${toString resolution.width}x${toString resolution.height}@${toString refreshRate}";
      }
      // optionalAttrs (display ? hdr) {
        hdr._props.mode = display.hdr;
      };
  };

  # Shrinks GTK/Qt windows built around 11pt text to macOS proportions.
  toolkitScale = mylib.display.getToolkitScale mylib.display.gtkDefaultPt;

  # Web-engine apps are already sized like on macOS; detected at build time to avoid IFD.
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

  focusRing =
    pkgs.runCommand "niri-focus-ring.kdl" {
      palette = "${config.catppuccin.sources.palette}/palette.json";
    } ''
      color=$(${getExe pkgs.jq} -r '.${config.catppuccin.flavor}.colors.blue.hex' $palette)
      printf 'layout {\n    focus-ring {\n        width 2\n        active-color "%s"\n    }\n}\n' "$color" > $out
    '';

  # macOS Golden Gate's window corners.
  macWindowCornerRadius = 20;
in {
  options.optionalModules.linux.niri = {
    enable = mkEnableOption "Niri window manager";
  };

  config = mkIf cfg.enable {
    # Enlarge Ghostty's font to cancel out toolkitScale.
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
                geometry-corner-radius = macWindowCornerRadius;
                geometry-corner-radius-exponent = "continuous";
                clip-to-geometry = true;
              };
            }
            {
              window-rule = {
                match._props = {
                  app-id = "^zen-beta$";
                  title = "^(Picture-in-Picture|ピクチャーインピクチャー)$";
                };
                open-floating = true;
                open-focused = false;
                focus-on-click = false;
                keep-aspect-ratio = true;
                remember-floating-position = true;
                snap-to-corners = true;
                sticky = true;
                focus-ring.off = {};
                border.off = {};
              };
            }
            {
              window-rule = {
                match._props.app-id = "com.mitchellh.ghostty";
                draw-border-with-background = false;
              };
            }
            {
              window-rule = {
                _children = [
                  # Remote desktop video would be resampled.
                  {exclude._props.app-id = ''^io\.unom\.punktfunk$'';}
                  # Noctalia's windows are already shrunk by its own ui_scale.
                  {exclude._props.app-id = ''^dev\.noctalia\.'';}
                ];
                scale-factor = toolkitScale;
                # Keeps web-engine apps' native menus shrunk when their windows aren't.
                popups.scale-factor = toolkitScale;
              };
            }
            # Must follow the rule above to override its scale-factor.
            {include = "${webEngineRule}";}
            {
              window-rule = {
                match._props.app-id = "^zen-beta$";
                # Zen's menus are already shrunk by ui.textScaleFactor.
                popups.scale-factor = 1.0;
              };
            }
            {include = "${focusRing}";}
          ]
          # [{ connector = "eDP-1"; resolution = { width = 1920; height = 1080; }; inch = 13.3; is_laptop = true; }] ->
          # output "eDP-1" { scale 1.304190; }
          ++ map mkNiriDisplayOutput displays;
      };
    };
  };
}
