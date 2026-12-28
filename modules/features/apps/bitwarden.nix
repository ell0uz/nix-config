_:
{
  flake.modules.homeManager.bitwarden =
    {
      lib,
      osConfig,
      pkgs,
      ...
    }:
    lib.mkIf (!osConfig.dendrix.isWSL) {
      # Official Bitwarden CLI (`bw`) and desktop client.
      # After switching, run: `bw config server https://vault.bitwarden.eu` and `bw login`.
      home.packages = with pkgs; [
        bitwarden-cli
        bitwarden-desktop
      ];

      programs.rbw.enable = lib.mkForce false;

      home.persistence."/persist" = lib.mkIf osConfig.dendrix.hasImpermanence {
        directories = [
          ".config/Bitwarden"
          ".config/Bitwarden CLI"
        ];
      };
    };
}
