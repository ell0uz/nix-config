{
  flake.modules.nixos.plasma6 =
    { lib, config, ... }:
    lib.mkIf (!config.dendrix.isWSL) {
      services = {
        desktopManager.plasma6.enable = true;
        displayManager.plasma-login-manager.enable = lib.mkDefault false;
      };

      environment.persistence."/persist" = lib.mkIf config.dendrix.hasImpermanence {
        directories = [ "/var/lib/AccountsService" ];
      };
    };

  flake.modules.homeManager.plasma6 =
    { osConfig, lib, ... }:
    lib.mkIf (osConfig.dendrix.hasImpermanence && !osConfig.dendrix.isWSL) {
      home.persistence."/persist" = {
        directories = [
          ".config/KDE"
          ".config/kde.org"
          ".config/plasma-workspace"
          ".local/share/kwalletd"
          ".local/share/kscreen"
          ".local/share/konsole"
          ".local/share/dolphin"
        ];
        files = [
          ".config/kdeglobals"
          ".config/kcmfonts"
          ".config/kcminputrc"
          ".config/kwinrc"
          ".config/kwinrulesrc"
          ".config/kglobalshortcutsrc"
          ".config/plasmashellrc"
          ".config/plasma-localerc"
          ".config/dolphinrc"
          ".config/konsolerc"
          ".config/kscreenlockerrc"
          ".config/ksmserverrc"
          ".config/mimeapps.list"
        ];
      };
    };
}
