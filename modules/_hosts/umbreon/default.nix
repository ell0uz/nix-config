{ config, inputs, ... }:
{
  imports = [
    ./hardware-configuration.nix
    inputs.self.nixosModules.disko-umbreon
  ];

  boot.supportedFilesystems = [ "ntfs" ];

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
  boot.loader.limine.extraEntries = ''
    /Netboot.xyz (NixOS Installer)
      protocol: efi
      path: boot():/efi/netboot/netboot.xyz.efi
  '';
  boot.blacklistedKernelModules = [ "nouveau" ];

  hardware.nvidia.prime = {
    offload = {
      enable = true;
      enableOffloadCmd = true;
    };
    intelBusId = "PCI:0@0:2:0";
    nvidiaBusId = "PCI:1@0:0:0";
  };

  wrappers.umbriel.settings = {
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
        sdr_gamut = "srgb";
        # Only takes effect for fullscreen windows matching a window_rule with tearing = true
        tearing = true;
      };
    };
  };

  # Home Manager stuff here
  home-manager.users.${config.dendrix.userName}.config = {
    services.easyeffects = {
      preset = {
        input = "macbook-alc255";
        output = "macbook-alc255";
      };
      extraPresets = {
        macbook-alc255 = {
          # INPUT: Clean, studio-like MacBook mic array feel on the ALC255
          input = {
            blocklist = [ ];
            "plugins_order" = [
              "rnnoise#0"
              "equalizer#0"
              "maximizer#0"
            ];
            "rnnoise#0" = {
              bypass = false;
              "enable-vad" = true;
              "input-gain" = 0.0;
              "model-path" = "";
              "output-gain" = 1.5;
              release = 180.0;
              "vad-thres" = 52.0;
              wet = 0.0;
            };
            "equalizer#0" = {
              bypass = false;
              mode = "IIR";
              "num-bands" = 3;
              "input-gain" = 0.0;
              "output-gain" = 0.0;
              left = {
                band0 = {
                  frequency = 90.0;
                  gain = 0.0;
                  mode = "RLC (BT)";
                  type = "Hi-pass";
                  q = 0.7;
                };
                band1 = {
                  frequency = 220.0;
                  gain = 2.0;
                  mode = "RLC (BT)";
                  type = "Bell";
                  q = 1.2;
                };
                band2 = {
                  frequency = 3500.0;
                  gain = 2.5;
                  mode = "RLC (BT)";
                  type = "Bell";
                  q = 1.4;
                };
              };
              right = {
                band0 = {
                  frequency = 90.0;
                  gain = 0.0;
                  mode = "RLC (BT)";
                  type = "Hi-pass";
                  q = 0.7;
                };
                band1 = {
                  frequency = 220.0;
                  gain = 2.0;
                  mode = "RLC (BT)";
                  type = "Bell";
                  q = 1.2;
                };
                band2 = {
                  frequency = 3500.0;
                  gain = 2.5;
                  mode = "RLC (BT)";
                  type = "Bell";
                  q = 1.4;
                };
              };
            };
            "maximizer#0" = {
              bypass = false;
              "input-gain" = 2.0;
              "output-gain" = 0.0;
              release = 100.0;
              threshold = -3.0;
            };
          };

          # OUTPUT: "Cupertino" MacBook speaker DSP philosophy for ALC255 2W drivers
          output = {
            blocklist = [ ];
            "plugins_order" = [
              "bass_enhancer#0"
              "equalizer#0"
              "maximizer#0"
            ];
            "bass_enhancer#0" = {
              bypass = false;
              amount = 4.0;
              harmonics = 8.5;
              scope = 110.0;
              floor = 75.0;
              "floor-active" = true;
            };
            "equalizer#0" = {
              bypass = false;
              mode = "IIR";
              "num-bands" = 5;
              "input-gain" = 0.0;
              "output-gain" = 0.0;
              left = {
                band0 = {
                  frequency = 80.0;
                  gain = 0.0;
                  mode = "RLC (BT)";
                  type = "Hi-pass";
                  q = 0.7;
                };
                band1 = {
                  frequency = 165.0;
                  gain = 3.0;
                  mode = "RLC (BT)";
                  type = "Bell";
                  q = 1.1;
                };
                band2 = {
                  frequency = 450.0;
                  gain = -2.0;
                  mode = "RLC (BT)";
                  type = "Bell";
                  q = 1.4;
                }; # Cuts plastic laptop boxiness
                band3 = {
                  frequency = 2800.0;
                  gain = 2.5;
                  mode = "RLC (BT)";
                  type = "Bell";
                  q = 1.3;
                }; # Vocal presence
                band4 = {
                  frequency = 9500.0;
                  gain = 2.5;
                  mode = "RLC (BT)";
                  type = "Hi-shelf";
                  q = 0.7;
                }; # Air/sparkle
              };
              right = {
                band0 = {
                  frequency = 80.0;
                  gain = 0.0;
                  mode = "RLC (BT)";
                  type = "Hi-pass";
                  q = 0.7;
                };
                band1 = {
                  frequency = 165.0;
                  gain = 3.0;
                  mode = "RLC (BT)";
                  type = "Bell";
                  q = 1.1;
                };
                band2 = {
                  frequency = 450.0;
                  gain = -2.0;
                  mode = "RLC (BT)";
                  type = "Bell";
                  q = 1.4;
                }; # Cuts plastic laptop boxiness
                band3 = {
                  frequency = 2800.0;
                  gain = 2.5;
                  mode = "RLC (BT)";
                  type = "Bell";
                  q = 1.3;
                }; # Vocal presence
                band4 = {
                  frequency = 9500.0;
                  gain = 2.5;
                  mode = "RLC (BT)";
                  type = "Hi-shelf";
                  q = 0.7;
                }; # Air/sparkle
              };
            };
            "maximizer#0" = {
              bypass = false;
              "input-gain" = 2.5;
              "output-gain" = 0.0;
              release = 80.0;
              threshold = -1.5;
            };
          };
        };
      };
    };
  };

  nixpkgs.hostPlatform = config.dendrix.system;
  networking.hostName = config.dendrix.hostname;
  system.stateVersion = config.dendrix.stateVersion;
}
