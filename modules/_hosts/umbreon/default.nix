{ config, ... }: {
  imports = [
    ./hardware-configuration.nix
  ];

  # Be sure to update this when swapDevices changed
  boot.resumeDevice = config.swapDevices [ 0 ].device;

  hardware.nvidia.prime = {
    offload = {
      enable = true;
      enableOffloadCmd = true;
    };
    intelBusId = "PCI:0@0:2:0";
    nvidiaBusId = "PCI:1@0:0:0";
  };

  nixpkgs.hostPlatform = config.dendrix.system;
  networking.hostName = config.dendrix.hostname;
  system.stateVersion = config.dendrix.stateVersion;
}
