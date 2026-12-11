{
  config,
  flaky,
  lib,
  options,
  pkgs,
  ...
}: {
  config = flaky.lib.multiConfig options {
    darwinConfig = {
      homebrew = {
        casks = ["yousician"];
        masApps =
          {
            GarageBand = 682658836;
            "HxMIDI Tools" = 6737767548;
          }
          // config.lib.local.iosApps {SoundCloud = 336353151;};
      };
      system.startup.chime = false;
    };
    homeConfig = {
      home.packages =
        [
          ## Nixpkgs version lacks the Cocoa GUI
          (config.lib.local.maybeCask "frescobaldi" {})
          pkgs.lilypond
        ]
        ++ lib.optionals (pkgs.stdenv.hostPlatform.system != "aarch64-linux") [
          pkgs.spotify
          ## not actually the same app, but access the same service
          (config.lib.local.maybeCask "tidal-hifi" {cask = "tidal";})
        ]
        ++ lib.optionals pkgs.stdenv.hostPlatform.isDarwin [
          # (pkgs.brewCasks.ableton-live-standard.overrideAttrs (old: let
          #   version = "6.0.1"; # version I have a license for
          # in {
          #   inherit version;
          #   src = pkgs.fetchurl {
          #     url = "https://cdn-downloads.ableton.com/channels/${version}/ableton_live_standard_${version}_64.dmg";
          #     hash = "";
          #   };
          # }))
          pkgs.brewCasks.lastfm
        ]
        ++ lib.optionals pkgs.stdenv.hostPlatform.isLinux [
          pkgs.rosegarden
        ];

      local.nixpkgs.allowedUnfreePackages = [
        "castlabs-electron" # Needed by `pkgs.tidal-hifi`
        "spotify"
      ];

      targets.darwin.defaults.NSGlobalDomain."com.apple.sound.beep.flash" =
        lib.mkIf pkgs.stdenv.hostPlatform.isDarwin true;
    };
    nixosConfig.services.pulseaudio.enable = false;
  };
}
