{
  mkLuksBtrfsDisko =
    {
      hostName,
      device,
      swapSize ? "24G",
    }:
    assert lib.assertMsg (lib.hasPrefix "/dev/disk/by-id/" device)
      "Disko device for ${hostName} must use a deterministic /dev/disk/by-id/ path, got: ${device}";
    {
      disko.devices = {
        disk = {
          nixos = {
            type = "disk";
            inherit device;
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
                  content = {
                    type = "luks";
                    name = "nixos";
                    extraFormatArgs = [
                      "--type"
                      "luks2"
                    ];
                    settings = {
                      allowDiscards = true;
                      bypassWorkqueues = true;
                    };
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
        };
      };
    };
}
