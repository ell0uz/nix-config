{
  flake.modules.nixos.nvidia-graphics =
    { lib, config, ... }:
    lib.mkIf config.dendrix.hasNvidia {
      hardware.graphics.enable = true;
      services.xserver.videoDrivers = [ "nvidia" ];
      hardware.nvidia = {
        open = true;
        branch = "production";
        modesetting.enable = lib.mkDefault true;
        powerManagement = {
          enable = true;
          finegrained = true;
        };
      };
      nixpkgs.config.cudaSupport = lib.mkDefault true;
    };
}
