{
  pkgs,
  lib,
  config,
  mylib,
  ...
}: let
  fonts = mylib.fonts;

  # 65-nonlatin.conf puts Noto CJK KR first, so prefer JP unless the text is tagged ko/zh.
  # qual="first" ignores the locale's lang that fontconfig appends; 70- runs after 65-.
  cjkLangConf = let
    # First match wins: exact tags first, then longer tags before their prefixes.
    regions = let
      tag = compare: lang: region: {inherit compare lang region;};
    in [
      (tag "eq" "zh" "SC")
      (tag "eq" "zh-hans" "SC")
      (tag "eq" "zh-hant" "TC")
      (tag "contains" "zh-hant-hk" "HK")
      (tag "contains" "zh-hant-mo" "HK")
      (tag "contains" "zh-hk" "HK")
      (tag "contains" "zh-mo" "HK")
      (tag "contains" "zh-hant" "TC")
      (tag "contains" "zh-tw" "TC")
      (tag "contains" "zh-hans" "SC")
      (tag "contains" "zh-cn" "SC")
      (tag "contains" "zh-sg" "SC")
      (tag "contains" "zh" "SC")
      (tag "contains" "ko" "KR")
    ];

    face = style: region: "Noto ${style} CJK ${region}";

    prepend = {
      tests,
      family,
      binding ? null,
    }:
      lib.concatMapStrings (line: line + "\n") (
        ["  <match target=\"pattern\">"]
        ++ map (test: "    ${test}") tests
        ++ [
          "    <edit name=\"family\" mode=\"prepend\"${lib.optionalString (binding != null) " binding=\"${binding}\""}><string>${family}</string></edit>"
          "  </match>"
        ]
      );
    langIs = compare: lang: ''<test name="lang" qual="first" compare="${compare}"><string>${lang}</string></test>'';
    langIsNot = lang: ''<test name="lang" qual="first" compare="not_contains"><string>${lang}</string></test>'';
    hasFamily = family: ''<test name="family" qual="any"><string>${family}</string></test>'';

    rulesFor = style:
      lib.concatMapStrings ({
        compare,
        lang,
        region,
      }:
        lib.optionalString (region != "KR") (prepend {
          tests = [(langIs compare lang) (hasFamily (face style "KR"))];
          family = face style region;
        })
        + prepend {
          tests = [(langIs compare lang) (hasFamily (face style "JP"))];
          family = face style region;
          binding = "same";
        })
      regions
      + prepend {
        tests = [(langIsNot "ko") (langIsNot "zh") (hasFamily (face style "KR"))];
        family = face style "JP";
      };
  in
    pkgs.writeTextDir "etc/fonts/conf.d/70-cjk-lang.conf" (''
        <?xml version="1.0"?>
        <!DOCTYPE fontconfig SYSTEM "urn:fontconfig:fonts.dtd">
        <fontconfig>
      ''
      + lib.concatMapStrings rulesFor ["Sans" "Serif" "Sans Mono"]
      + ''
        </fontconfig>
      '');
in {
  config = lib.mkIf config.optionalModules.nixos.gui.enable {
    fonts = {
      # noto-fonts-cjk-sans and -serif carry every regional face, Mono included.
      packages = fonts.packages pkgs (fonts.terminal ++ [fonts.editor fonts.sans fonts.serif fonts.emoji fonts.ui]);
      fontDir.enable = true;
      fontconfig = {
        defaultFonts = {
          serif = [fonts.serif.name fonts.emoji.name];
          sansSerif = [fonts.sans.name fonts.emoji.name];
          monospace = [fonts.mono.name fonts.emoji.name];
          emoji = [fonts.emoji.name];
        };
        # Internal, but it is the module's only way to add a file at a given priority.
        confPackages = [cjkLangConf];
      };
    };
  };
}
