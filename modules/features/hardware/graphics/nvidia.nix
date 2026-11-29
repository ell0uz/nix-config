{
  flake.modules.nixos.nvidia-graphics = {lib,...}: {
    hardware.graphics.enable = true;
    services.xserver.videoDrivers = [ "nvidia" ];
    hardware.nvidia = {
      open = true;
      nvidia.branch = "production";
      modesetting.enable = lib.mkDefault true;
    };
    nixpkgs.config.cudaSupport = lib.mkDefault true;
  };
}
