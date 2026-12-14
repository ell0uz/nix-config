{
  flake.modules.homeManager.vesktop =
    { lib, osConfig, ... }:
    lib.mkIf (!osConfig.dendrix.isWSL) {
      programs.vesktop = {
        # TODO: SWITCH TO NIXCORD
        enable = true;
        settings = {
          discordBranch = "stable";
          hardwareAcceleration = true;
          # This could improve performance but may cause graphical glitches.
          hardwareVideoAcceleration = false;
          # Make it default as t
          hardwareVideoEncoding = lib.mkDefault true;
          nativeTitleBar = true;
          staticTitle = true;
          enableMenu = false;
          enableShadow = false;
          enableRoundedCorners = false;
          # To not get flashbanged
          enableSplashScreen = true;
          tray = true;
          minimizeToTray = true;
          clickTrayToShowHide = true;
          disableMinSize = false;
          disableSmoothScroll = false;
          enableTaskbarFlashing = true;
          # Enable RPC
          arRPC = true;
          # The default browser is good enough
          openLinksWithElectron = false;
          autoStartMinimized = false;
          appBadge = true;
          webRTCIPHandlingPolicy = "default";
          splashTheming = false;
        };
      };

      home.persistence."/persist" = lib.mkIf osConfig.dendrix.hasImpermanence {
        directories = [ ".config/vesktop" ];
      };
    };
}
