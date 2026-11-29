{
  flake.modules.nixos.nvidia-graphics = {
    hardware.graphics.enable = true;
    services.xserver.videoDrivers = [ "nvidia" ];
    hardware.nvidia = {
      open = true;
      nvidia.branch = "production";
      modesetting.enable = true;
    };
  };
}
