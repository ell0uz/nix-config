{
  flake.modules.nixos.audio =
    { lib, config, ... }:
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
        jack.enable = true;
      };
    };
}
