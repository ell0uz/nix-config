{
  flake.modules.nixos.audio =
    {
      lib,
      config,
      pkgs,
      ...
    }:
    lib.mkIf (!config.dendrix.isWSL) {
      # Save volume state on shutdown
      hardware.alsa.enablePersistence = true;
      # rtkit (optional, recommended) allows Pipewire to use the realtime scheduler for increased performance.
      security.rtkit.enable = lib.mkDefault true;
      services.pipewire = {
        enable = true; # if not already enabled
        alsa.enable = true;
        alsa.support32Bit = true;
        pulse.enable = true;
        wireplumber.enable = true;
      };
      environment.systemPackages = with pkgs; [
        pipewire.jack # replaces pipewire.jack.enable with pw-jack
      ];
    };
}
