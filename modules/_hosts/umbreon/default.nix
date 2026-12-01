{ config, ... }:
{
  imports = [
    ./hardware-configuration.nix
  ];

  # LUKS2 encrypted container unlocked in systemd-initrd as /dev/mapper/cryptroot.
  # Replace both UUIDs below with output from `sudo blkid` after partitioning.
  boot.initrd.luks.devices."cryptroot" = {
    device = "/dev/disk/by-uuid/REPLACE-WITH-LUKS-PARTITION-UUID";
    allowDiscards = true;
    bypassWorkqueues = true;
  };

  fileSystems."/boot" = {
    device = "/dev/disk/by-uuid/REPLACE-WITH-ESP-PARTITION-UUID";
    fsType = "vfat";
    options = [
      "fmask=0077"
      "dmask=0077"
    ];
  };

  # Btrfs subvolume mounts matching modules/disko.nix
  fileSystems."/" = {
    device = "/dev/mapper/cryptroot";
    fsType = "btrfs";
    options = [
      "subvol=@root"
      "compress=zstd"
      "noatime"
    ];
  };

  fileSystems."/nix" = {
    device = "/dev/mapper/cryptroot";
    fsType = "btrfs";
    options = [
      "subvol=@nix"
      "compress=zstd"
      "noatime"
    ];
  };

  fileSystems."/persist" = {
    device = "/dev/mapper/cryptroot";
    fsType = "btrfs";
    neededForBoot = true;
    options = [
      "subvol=@persist"
      "compress=zstd"
      "noatime"
    ];
  };

  fileSystems."/var/log" = {
    device = "/dev/mapper/cryptroot";
    fsType = "btrfs";
    neededForBoot = true;
    options = [
      "subvol=@log"
      "compress=zstd"
      "noatime"
    ];
  };

  fileSystems."/.swapvol" = {
    device = "/dev/mapper/cryptroot";
    fsType = "btrfs";
    options = [
      "subvol=@swap"
      "noatime"
    ];
  };

  # Btrfs swapfile for suspend-then-hibernate.
  # After creating /.swapvol/swapfile, obtain the physical offset with:
  #   sudo btrfs inspect-internal map-swapfile -r /.swapvol/swapfile
  swapDevices = [
    { device = "/.swapvol/swapfile"; }
  ];

  boot.resumeDevice = "/dev/mapper/cryptroot";
  # boot.kernelParams = [ "resume_offset=REPLACE_WITH_MAP_SWAPFILE_OFFSET" ];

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
