{
  flake.modules.homeManager.brave-origin =
    {
      osConfig,
      lib,
      pkgs,
      ...
    }:
    lib.mkIf (!osConfig.dendrix.isWSL) {
      programs.brave-origin = {
        enable = true;
        # Chromium only auto-detects libsecret on GNOME/KDE; Umbriel would fall back to plaintext
        commandLineArgs = [ "--password-store=gnome-libsecret" ];
        dictionaries = [
          pkgs.hunspellDictsChromium.en_US
        ];
      };

      home.persistence."/persist" = lib.mkIf osConfig.dendrix.hasImpermanence {
        directories = [ ".config/BraveSoftware" ];
      };
    };
}
