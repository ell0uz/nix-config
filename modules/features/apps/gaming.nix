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
        protontricks.enable = true;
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
            ];
        };
      };

      # General controller support (Xbox Wireless/Bluetooth, DualShock/DualSense, Switch Pro, 8BitDo, etc.)
      hardware.uinput.enable = true;
      hardware.xpadneo.enable = true;
      services.udev = {
        packages = with pkgs; [
          game-devices-udev-rules
        ];
        extraRules = ''
          SUBSYSTEM=="powercap", KERNEL=="intel-rapl:*", ACTION=="add|change", RUN+="${pkgs.coreutils}/bin/chgrp wheel /sys/%p/energy_uj", RUN+="${pkgs.coreutils}/bin/chmod g+r /sys/%p/energy_uj"
        '';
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
