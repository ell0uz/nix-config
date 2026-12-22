{ config, inputs, ... }:
{
  imports = [
    ./hardware-configuration.nix
    inputs.self.nixosModules.disko-umbreon
  ];

  boot.supportedFilesystems = [ "ntfs" ];
  boot.loader.limine.extraEntries = ''
    /Windows
      protocol: efi
      path: uuid(15fb9b90-4647-48d8-abbc-5e5b351ddcf8):/EFI/Microsoft/Boot/bootmgfw.efi
  '';

  fileSystems."/persist".neededForBoot = true;
  fileSystems."/var/log".neededForBoot = true;
  # Scrub the Btrfs pool once via "/" instead of every subvolume mount
  services.btrfs.autoScrub = {
    enable = true;
    interval = "monthly";
    fileSystems = [ "/" ];
  };

  time.timeZone = "Asia/Tashkent";
  # Useless as Secure Boot won't enable in AORUS
  boot.loader.limine.secureBoot.enable = false;
  # Btrfs swapfile for suspend-then-hibernate.
  # After creating /.swapvol/swapfile, obtain the physical offset with:
  #   sudo btrfs inspect-internal map-swapfile -r /.swapvol/swapfile
  boot.resumeDevice = "/dev/mapper/nixos";
  boot.kernelParams = [
    "resume_offset=533760"
    "i915.enable_guc=2"
    "i915.enable_psr=0"
  ];
  hardware.nvidia.prime = {
    offload = {
      enable = true;
      enableOffloadCmd = true;
    };
    intelBusId = "PCI:0@0:2:0";
    nvidiaBusId = "PCI:1@0:0:0";
  };

  home-manager.users.${config.dendrix.userName}.programs.umbriel.settings = {
    input.device = [
      {
        name = "Touchpad";
        sensitivity = 1;
      }
    ];
    output = {
      eDP-1 = {
        workspace_axis = "vertical";
        mode = "1920x1080@240";
        position = [
          0
          0
        ];
        scale = 1;
        bit_depth = 8;
        hdr = "off";
        color_profile = "${./D6500.icm}";
        sdr_gamut = "native";
        # Only takes effect for fullscreen windows matching a window_rule with tearing = true
        tearing = true;
      };
    };
  };

  nixpkgs.hostPlatform = config.dendrix.system;
  networking.hostName = config.dendrix.hostname;
  system.stateVersion = config.dendrix.stateVersion;
}
