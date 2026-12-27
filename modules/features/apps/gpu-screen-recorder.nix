{
  flake.modules.nixos.gpu-screen-recorder =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    lib.mkIf (!config.dendrix.isWSL) {
      # Configures the gsr-kms-server capability wrapper for rootless KMS capture.
      programs.gpu-screen-recorder.enable = true;

      environment.systemPackages = with pkgs; [
        gpu-screen-recorder-ui
        gpu-screen-recorder-notification
      ];
    };

  flake.modules.homeManager.gpu-screen-recorder =
    { osConfig, lib, ... }:
    lib.mkIf (!osConfig.dendrix.isWSL && osConfig.dendrix.hasImpermanence) {
      home.persistence."/persist" = {
        directories = [
          ".config/gpu-screen-recorder"
        ];
      };
    };
}
