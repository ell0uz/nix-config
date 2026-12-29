{
  flake.modules.nixos.gaming =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    lib.mkIf (!config.dendrix.isWSL) {
      programs.steam = {
        enable = true;
        remotePlay.openFirewall = true;
        dedicatedServer.openFirewall = true;
        localNetworkGameTransfers.openFirewall = true;
        gamescopeSession.enable = true;
        protontricks.enable = true;
        # Fix Steam controller mouse input on Wayland compositors
        extest.enable = true;
        # Required by 2026 Steam Controller for firmware communication
        extraPackages = with pkgs; [
          hidapi
        ];
        extraCompatPackages = with pkgs; [
          proton-ge-bin
        ];
        # Fix tiny X11 core cursor inside pressure-vessel container and add
        # common Gamescope/Xorg runtime libs for Steam games.
        package = pkgs.steam.override {
          extraProfile = ''
            export XCURSOR_PATH="${config.dendrix.cursor.package}/share/icons''${XCURSOR_PATH:+:$XCURSOR_PATH}"
          '';
          extraPkgs =
            pkgs': with pkgs'; [
              libXcursor
              libXi
              libXinerama
              libXScrnSaver
              libpng
              libpulseaudio
              libvorbis
              stdenv.cc.cc.lib
              libkrb5
              keyutils
              hidapi
            ];
        };
      };

      hardware.graphics.enable32Bit = true;

      environment.systemPackages = with pkgs; [
        steam-run
        steamcmd
        protonup-qt
        lutris
        heroic
      ];
    };

  flake.modules.homeManager.gaming =
    {
      osConfig,
      lib,
      ...
    }:
    lib.mkIf (!osConfig.dendrix.isWSL && osConfig.dendrix.hasImpermanence) {
      home.persistence."/persist" = {
        directories = [
          ".local/share/Steam"
          ".steam"
          ".local/share/lutris"
          ".config/heroic"
        ];
      };
    };
}
