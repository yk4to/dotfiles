{
  config,
  hostConfig,
  inputs,
  lib,
  machines,
  mylib,
  pkgs,
  vars,
  ...
}:
with lib; let
  cfg = config.optionalModules.nixos.sunshine;

  niri = getExe config.programs.niri.package;
  physicalOutputs = map (display: display.connector) (hostConfig.displays or []);

  # `--creds` replaces only the login in sunshine_state.json, keeping paired clients
  setCredentials = pkgs.writeShellScript "sunshine-set-credentials" ''
    exec ${getExe config.services.sunshine.package} ${pkgs.writeText "empty.conf" ""} \
      --creds ${vars.username} "$(cat ${config.age.secrets.sunshine-password.path})"
  '';

  # Machines paired under `moonlightName` get their own display's scale
  clients = filterAttrs (_: machine: machine ? moonlightName && machine ? displays) machines;
  clientScales = concatStrings (mapAttrsToList (_: machine: ''
      ${escapeShellArg machine.moonlightName}) scale=${toString (mylib.display.getScale (head machine.displays))} ;;
    '')
    clients);
  hostScale = toString (mylib.display.getScale (head hostConfig.displays));

  niriEnv = ''
    : "''${NIRI_SOCKET:=$(ls "$XDG_RUNTIME_DIR"/niri.wayland-*.sock | head -n1)}"
    export NIRI_SOCKET
  '';

  # Streams a virtual output sized to the client, with the physical monitors off so the
  # windows move onto it
  startStream = pkgs.writeShellScript "sunshine-start-stream" ''
    set -eu
    ${niriEnv}
    case "''${SUNSHINE_CLIENT_NAME:-}" in
    ${clientScales}  *) scale=${hostScale} ;;
    esac
    ${niri} msg remove-virtual-output sunshine 2>/dev/null || true
    ${niri} msg create-virtual-output --name sunshine \
      --width "$SUNSHINE_CLIENT_WIDTH" --height "$SUNSHINE_CLIENT_HEIGHT" \
      --refresh-rate "$SUNSHINE_CLIENT_FPS"
    ${niri} msg output sunshine scale "$scale"
    ${concatMapStrings (output: "${niri} msg output ${output} off\n") physicalOutputs}
  '';

  stopStream = pkgs.writeShellScript "sunshine-stop-stream" ''
    set -u
    ${niriEnv}
    ${concatMapStrings (output: "${niri} msg output ${output} on\n") physicalOutputs}
    ${niri} msg remove-virtual-output sunshine
  '';
in {
  options.optionalModules.nixos.sunshine = {
    enable = mkEnableOption "Sunshine, a game stream host for Moonlight";
  };

  config = mkIf cfg.enable {
    services.sunshine = {
      enable = true;
      # NVENC needs CUDA for captured frames, and nixpkgs builds Sunshine without it
      package = pkgs.sunshine.override {cudaSupport = true;};
      autoStart = true;
      # Reached over Tailscale only
      openFirewall = false;
      settings = {
        # wlr-screencopy can capture niri's virtual outputs, which KMS can't see
        capture = "wlr";
        output_name = "sunshine";
        encoder = "nvenc";
        global_prep_cmd = builtins.toJSON [
          {
            do = "${startStream}";
            undo = "${stopStream}";
          }
        ];
      };
    };

    # NixOS doesn't read the package's modules-load.d
    boot.kernelModules = ["uhid"];

    age.secrets.sunshine-password = {
      file = "${inputs.secrets}/sunshine.age";
      owner = vars.username;
      mode = "400";
    };

    systemd.user.services.sunshine.serviceConfig.ExecStartPre = "${setCredentials}";
  };
}
