{
  pkgs,
  config,
  lib,
  mylib,
  machines,
  otherMachineNames,
  ...
}:
with lib; let
  cfg = config.optionalModules.base.vscode;
  machineRemotePlatforms = genAttrs otherMachineNames (
    name: let
      inherit (machines.${name}) platform;
    in
      if platform.isLinux
      then "linux"
      else if platform.isDarwin
      then "macOS"
      else throw "Unsupported VS Code Remote SSH platform for system ${platform.system}"
  );
in {
  options.optionalModules.base.vscode = {
    enable = mkEnableOption "Visual Studio Code";

    useGnomeLibsecret = mkOption {
      type = types.bool;
      default = false;
      description = "Use gnome-libsecret as VS Code password store.";
    };
  };

  config = mkIf cfg.enable {
    programs.vscode = {
      enable = true;

      profiles.default = {
        # disable auto update
        enableUpdateCheck = false;

        # NOTE: Extensions installed without Nix must be updated manually
        # because extension update check is set to disabled
        enableExtensionUpdateCheck = false;

        extensions = with pkgs.vscode-marketplace-release; [
          # General
          ms-ceintl.vscode-language-pack-ja # japanese language pack

          # Themes
          # zhuangtongfa.material-theme # Atom One Dark Theme
          # pkief.material-icon-theme # material icons

          # AI
          # github.copilot-chat # GitHub Copilot Chat
          # github.copilot # GitHub Copilot
          openai.chatgpt # ChatGPT (Codex)

          # Git / GitHub
          # github.vscode-pull-request-github # github pull requests
          # github.vscode-github-actions # github actions
          # eamodio.gitlens # gitlens

          # Containers
          ms-vscode-remote.remote-containers # remote containers
          # ms-azuretools.vscode-docker # docker support

          # Nix
          jnoortheen.nix-ide # nix support
          # kamadorueda.alejandra # alejandra (nix formatter) support

          # Language Support
          # idleberg.applescript # applescript support
          # denoland.vscode-deno # deno support
          # tamasfe.even-better-toml # toml support
          mechatroner.rainbow-csv # csv support
          # mariomatheu.syntax-project-pbxproj # Xcode syntax support
          # mhcpnl.xcodestrings # Xcode strings support
          # coolbear.systemd-unit-file # systemd unit file support
          # rowewilsonfrederiskholme.wikitext # wiki syntax support

          # Markdown
          yzhang.markdown-all-in-one # markdown support
          bierner.markdown-emoji # add emoji syntax support
          bierner.markdown-preview-github-styles # github markdown styles

          # C/C++
          # ms-vscode.cpptools
          xaver.clang-format

          # Utilities
          naumovs.color-highlight # highlight colors
          anseki.vscode-color # color picker
          simonsiefke.svg-preview # preview svg files
          oderwat.indent-rainbow # make indentation more readable
          usernamehw.errorlens # highlight the entire line

          # Web Development
          ms-vscode.live-server # host a local server
          dbaeumer.vscode-eslint # eslint support
          stylelint.vscode-stylelint # stylelint support
          yoavbls.pretty-ts-errors # make typescript errors pretty
          # formulahendry.auto-rename-tag # rename tags
          vunguyentuan.vscode-css-variables # autocomplete css variables
          # bradgashler.htmltagwrap # wrap html tags
          bradlc.vscode-tailwindcss # tailwindcss support

          # Linters / Formatters
          editorconfig.editorconfig # editorconfig support
          esbenp.prettier-vscode # prettier support

          # Others
          # platformio.platformio-ide
        ];

        userSettings = {
          "editor.fontFamily" = mylib.fonts.css [mylib.fonts.editor.name "Menlo" "Monaco" "Courier New" "monospace"];
          "editor.fontSize" = 14;
          "editor.inlineSuggest.enabled" = true;
          "editor.tabSize" = 2;

          "editor.formatOnPaste" = true;
          "editor.formatOnSave" = true;

          "editor.inlayHints.enabled" = "offUnlessPressed";

          # A cell grid like Ghostty's, so the same fonts as there.
          "terminal.integrated.fontFamily" = mylib.fonts.css (map (font: font.name) mylib.fonts.terminal);
          "terminal.integrated.fontSize" = 13;
          "terminal.integrated.cursorStyle" = "line";

          "workbench.startupEditor" = "none"; # disable welcome page
          "workbench.editor.empty.hint" = "hidden";
          "workbench.secondarySideBar.defaultVisibility" = "hidden"; # don't auto-open chat

          "window.commandCenter" = false; # disable command center on title bar

          "git.confirmSync" = false;
          "git.autofetch" = true;
          "git.openRepositoryInParentFolders" = "never";

          "extensions.ignoreRecommendations" = true;

          # Extensions
          "biome.requireConfiguration" = true;
          "prettier.requireConfig" = true;
          "wikitext.host" = "ja.wikipedia.org";
          # "platformio-ide.useBuiltinPIOCore" = false;

          # Remote Development
          "remote.SSH.useLocalServer" = false;
          "remote.autoForwardPortsSource" = "hybrid";
          "remote.SSH.remotePlatform" = machineRemotePlatforms;

          # Nix
          "nix.enableLanguageServer" = true;
          "nix.serverPath" = "nixd";
          "nix.formatterPath" = "${pkgs.alejandra}/bin/alejandra";
          "nix.serverSettings"."nixd"."formatting"."command" = ["${pkgs.alejandra}/bin/alejandra"];
          "[nix]"."editor.defaultFormatter" = "jnoortheen.nix-ide";

          # C/C++
          "[c]"."editor.defaultFormatter" = "xaver.clang-format";
          "[cpp]"."editor.defaultFormatter" = "xaver.clang-format";
          "clang-format.executable" = "${pkgs.clang-tools}/bin/clang-format";
          "C_Cpp.clang_format_path" = "${pkgs.clang-tools}/bin/clang-format";

          "json.schemaDownload.trustedDomains" = {
            "https://schemastore.azurewebsites.net/" = true;
            "https://raw.githubusercontent.com/microsoft/vscode/" = true;
            "https://raw.githubusercontent.com/devcontainers/spec/" = true;
            "https://www.schemastore.org/" = true;
            "https://json.schemastore.org/" = true;
            "https://json-schema.org/" = true;
            "https://developer.microsoft.com/json-schemas/" = true;
            "https://biomejs.dev" = true;
          };

          "redhat.telemetry.enabled" = false;
        };
      };
    };

    # launch the copied app so the Dock shows one icon
    home.packages = mkIf pkgs.stdenv.hostPlatform.isDarwin [
      (hiPrio (pkgs.writeShellScriptBin "code" ''
        exec "${config.home.homeDirectory}/${config.targets.darwin.copyApps.directory}/Visual Studio Code.app/Contents/Resources/app/bin/code" "$@"
      ''))
    ];

    home.file.".vscode/argv.json".text = builtins.toJSON (
      {
        enable-crash-reporter = false;
        locale = "ja";
      }
      // optionalAttrs cfg.useGnomeLibsecret {
        password-store = "gnome-libsecret";
      }
    );
  };
}
