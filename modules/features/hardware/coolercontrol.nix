{
  flake.modules.nixos.coolercontrol =
    {
      config,
      lib,
      ...
    }:
    lib.mkIf (!config.dendrix.isWSL) {
      programs.coolercontrol = {
        enable = true;
        plugins.enable = true;
      };

      environment.persistence."/persist" = lib.mkIf config.dendrix.hasImpermanence {
        directories = [
          "/var/lib/coolercontrol"
          "/etc/coolercontrol"
        ];
      };
    };
}
