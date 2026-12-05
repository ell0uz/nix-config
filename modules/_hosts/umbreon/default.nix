{ config, ... }:
{
  imports = [
    ./hardware-configuration.nix
  ];

  boot.loader.limine.extraEntries = ''
      /Windows
        protocol: efi
        path: uuid(15fb9b90-4647-48d8-abbc-5e5b351ddcf8):/EFI/Microsoft/Boot/bootmgfw.efi
    '';

  # LUKS2 encrypted container unlocked in systemd-initrd as /dev/mapper/nixos.
  # Replace both UUIDs below with output from `sudo blkid` after partitioning.
  boot.initrd.luks.devices."nixos" = {
    device = "/dev/disk/by-uuid/9b3364df-8542-4d16-a0e6-e00795c9d855";
    allowDiscards = true;
    bypassWorkqueues = true;
  };

  fileSystems."/boot" = {
    device = "/dev/disk/by-uuid/1429-7DD8";
    fsType = "vfat";
    options = [
      "fmask=0077"
      "dmask=0077"
    ];
  };

  # Btrfs subvolume mounts matching modules/disko.nix
  fileSystems."/" = {
    device = "/dev/mapper/nixos";
    fsType = "btrfs";
    options = [
      "subvol=@root"
      "compress=zstd"
      "noatime"
    ];
  };

  fileSystems."/nix" = {
    device = "/dev/mapper/nixos";
    fsType = "btrfs";
    options = [
      "subvol=@nix"
      "compress=zstd"
      "noatime"
    ];
  };

  fileSystems."/persist" = {
    device = "/dev/mapper/nixos";
    fsType = "btrfs";
    neededForBoot = true;
    options = [
      "subvol=@persist"
      "compress=zstd"
      "noatime"
    ];
  };

  fileSystems."/var/log" = {
    device = "/dev/mapper/nixos";
    fsType = "btrfs";
    neededForBoot = true;
    options = [
      "subvol=@log"
      "compress=zstd"
      "noatime"
    ];
  };

  fileSystems."/.swapvol" = {
    device = "/dev/mapper/nixos";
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

  time.timeZone = "Asia/Tashkent";
  # Useless as Secure Boot won't enable in AORUS
  boot.loader.limine.secureBoot.enable = false;
  boot.resumeDevice = "/dev/mapper/nixos";
  boot.kernelParams = [ "resume_offset=533760" ];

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
