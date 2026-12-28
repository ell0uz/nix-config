{ config, inputs, ... }:
let
  inherit (config.identity.git) email;
in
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
      # Uses identity.git.email by default; override if your Bitwarden email differs.
      programs.rbw = {
        enable = true;
        package = inputs.rbw-enhanced.packages.${pkgs.stdenv.hostPlatform.system}.default;
        settings = {
          inherit email;
          base_url = "https://vault.bitwarden.eu";
          system_auth = true;
          persistent_login = true;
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
