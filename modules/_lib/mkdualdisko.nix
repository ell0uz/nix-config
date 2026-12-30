{ lib }:
{
  hostName,
  devices,
  swapSize ? "24G",
  dataMount ? "/data",
}:
assert lib.assertMsg (
  builtins.length devices == 2
) "Dual-disk layout for ${hostName} requires exactly 2 devices [ primary secondary ].";
assert lib.assertMsg (lib.all (
  d: lib.hasPrefix "/dev/disk/by-id/" d
) devices) "All Disko devices for ${hostName} must use deterministic /dev/disk/by-id/ paths.";
let
  primaryDevice = builtins.elemAt devices 0;
  secondaryDevice = builtins.elemAt devices 1;

  mkLuks =
    { name, content }:
    {
      type = "luks";
      inherit name content;
      extraFormatArgs = [
        "--type"
        "luks2"
      ];
      settings = {
        allowDiscards = true;
        bypassWorkqueues = true;
      };
    };
in
{
  disko.devices = {
    disk = {
      nixos = {
        type = "disk";
        device = primaryDevice;
        content = {
          type = "gpt";
          partitions = {
            NIXOS = {
              priority = 1;
              name = "NIXOS";
              size = "1G";
              type = "EF00";
              content = {
                type = "filesystem";
                format = "vfat";
                mountpoint = "/boot";
                mountOptions = [
                  "fmask=0077"
                  "dmask=0077"
                ];
              };
            };
            nixos = {
              name = "luks";
              size = "100%";
              content = mkLuks {
                name = "nixos";
                content = {
                  type = "btrfs";
                  extraArgs = [ "-f" ];
                  postCreateHook = ''
                    MNTPOINT=$(mktemp -d)
                    mount -t btrfs -o subvolid=5 /dev/mapper/nixos "$MNTPOINT"
                    trap 'umount "$MNTPOINT" || true; rmdir "$MNTPOINT" || true' EXIT
                    if [[ ! -e "$MNTPOINT/@root-blank" ]]; then
                      btrfs subvolume snapshot -r "$MNTPOINT/@root" "$MNTPOINT/@root-blank"
                    fi
                  '';
                  subvolumes = {
                    "/@root" = {
                      mountpoint = "/";
                      mountOptions = [
                        "compress=zstd"
                        "noatime"
                      ];
                    };
                    "/@nix" = {
                      mountpoint = "/nix";
                      mountOptions = [
                        "compress=zstd"
                        "noatime"
                      ];
                    };
                    "/@persist" = {
                      mountpoint = "/persist";
                      mountOptions = [
                        "compress=zstd"
                        "noatime"
                      ];
                    };
                    "/@log" = {
                      mountpoint = "/var/log";
                      mountOptions = [
                        "compress=zstd"
                        "noatime"
                      ];
                    };
                    "/@swap" = {
                      mountpoint = "/.swapvol";
                      mountOptions = [ "noatime" ];
                      swap.swapfile.size = swapSize;
                    };
                  };
                };
              };
            };
          };
        };
      };

      data = {
        type = "disk";
        device = secondaryDevice;
        content = {
          type = "gpt";
          partitions = {
            data = {
              name = "luks-data";
              size = "100%";
              content = mkLuks {
                name = "data";
                content = {
                  type = "filesystem";
                  format = "xfs";
                  extraArgs = [ "-f" ];
                  mountpoint = dataMount;
                  mountOptions = [
                    "noatime"
                    "nodiratime"
                    "discard"
                    "x-systemd.automount"
                    "x-systemd.idle-timeout=300" # Unmounts after 5 minutes of inactivity
                    "x-systemd.device-timeout=5s"
                    "user" # Allows manual user mounting if needed
                  ];
                };
              };
            };
          };
        };
      };
    };
  };
}
