{
  flake.modules.nixos.lact =
    { config, lib, ... }:
    lib.mkIf (!config.dendrix.isWSL) {
      # Installs both `lact` (GUI/CLI) and `lactd`.
      # Leave `settings` empty so lactd owns /etc/lact/config.yaml and the GUI
      # can save changes; see lact.config.example.yaml for a starting point.
      services.lact.enable = true;

      environment.persistence."/persist" = lib.mkIf config.dendrix.hasImpermanence {
        directories = [
          "/etc/lact"
        ];
      };
    };
}
