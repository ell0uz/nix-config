{
  flake.modules.homeManager.rbw =
    {
      lib,
      osConfig,
      pkgs,
      ...
    }:
    lib.mkIf (!osConfig.dendrix.isWSL) {
      # Unofficial Rust Bitwarden client with background agent (rbw-agent).
      # Set your Bitwarden email below (or run `rbw config set email <you>` once).
      programs.rbw = {
        enable = true;
        settings = {
          pinentry = pkgs.pinentry-qt;
          lock_timeout = 3600;
          sync_interval = 3600;
        };
      };

      home.persistence."/persist" = lib.mkIf osConfig.dendrix.hasImpermanence {
        directories = [
          ".config/rbw"
          ".local/share/rbw"
        ];
      };
    };
}
