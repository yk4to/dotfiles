{
  config,
  inputs,
  lib,
  pkgs,
  vars,
  ...
}:
with lib;
let
  cfg = config.optionalModules.nixos.pods;

  # Pods pauses and resumes playback, but leaves the output on the AirPods.
  switchOutput = pkgs.writeShellApplication {
    name = "pods-switch-output";
    runtimeInputs = [
      config.home-manager.users.${vars.username}.services.pods.package
      config.services.pipewire.package
      pkgs.jq
    ];
    text = ''
      query() {
        pw-dump | jq -r --arg target "$1" '
          map(select(.type == "PipeWire:Interface:Device" and .info.props["device.vendor.id"] == "bluetooth:004c").id) as $apple
          | [.[] | .info.props? // empty | select(."media.class" == "Audio/Sink")] as $sinks
          | ($sinks | map(select(."device.id" as $id | $apple | index($id))) | first."node.name") as $airpods
          | ($sinks | map(select(."node.name" | startswith("alsa_output."))) | max_by(."priority.session")."node.name") as $speakers
          | [.[] | .metadata[]? | select(.key == "default.audio.sink" or .key == "default.configured.audio.sink").value.name] as $defaults
          | {$airpods, speakers: (if $airpods == null then null elif any($defaults[]; . == $airpods) then $speakers else "keep" end)}[$target] // empty'
      }

      switch_to() {
        # The output shows up a little after the AirPods connect.
        for _ in {1..20}; do
          name=$(query "$1")
          if [ -n "$name" ]; then
            [ "$name" = keep ] ||
              pw-metadata 0 default.configured.audio.sink "{\"name\":\"$name\"}" Spa:String:JSON > /dev/null
            return
          fi
          sleep 0.5
        done
      }

      state=
      while true; do
        # Both buds can read as out for a moment while they are handled.
        timeout=()
        if [ "$state" = out ]; then timeout=(-t 1); fi

        if read -r "''${timeout[@]}" state; then
          # Pods resumes only if the AirPods are the output once the second bud is in.
          if [ "$state" = in ]; then switch_to airpods; fi
        elif (($? > 128)); then
          state=
          switch_to speakers
        else
          exit 1
        fi
      done < <(
        pods watch | jq --unbuffered -nr '
          foreach (inputs | if .connected | not then "gone" elif .left.in_ear or .right.in_ear then "in" else "out" end) as $new
            ({}; {$new, changed: (.new != $new)}; select(.changed).new)'
      )
    '';
  };
in {
  options.optionalModules.nixos.pods = {
    enable = mkEnableOption "Pods, AirPods controls and microphone";
  };

  config = mkIf cfg.enable {
    hardware.bluetooth = {
      enable = true;
      # Pods needs the advertisement monitor for the case battery and auto connect.
      settings.General.Experimental = true;
    };

    # Forwards double and triple presses of the stem to media players.
    systemd.user.services.mpris-proxy.wantedBy = ["default.target"];

    systemd.user.services.pods-switch-output = {
      description = "Move the sound to the speakers while both AirPods are out";
      wantedBy = ["graphical-session.target"];
      partOf = ["graphical-session.target"];
      after = [
        "graphical-session.target"
        "podsd.service"
      ];
      serviceConfig = {
        ExecStart = getExe switchOutput;
        Restart = "always";
        RestartSec = 5;
      };
    };

    home-manager.users.${vars.username} = {
      imports = [inputs.pods.homeManagerModules.default];
      services.pods.enable = true;
    };
  };
}
