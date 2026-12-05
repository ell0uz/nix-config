{ inputs, ... }:
{
  imports = [
    inputs.disko.flakeModules.default
  ];

  # Declarative GPT + LUKS2 + Btrfs layout for umbreon.
  # Apply from the Live ISO inside your cloned flake:
  #   sudo nix --experimental-features "nix-command flakes" run github:nix-community/disko/latest -- --mode destroy,format,mount --flake .#umbreon
  flake.diskoConfigurations.umbreon = {
    disko.devices = {
      disk = {
        nixos = {
          type = "disk";
          # IMPORTANT: On dual-NVMe laptops, /dev/nvme0n1 vs /dev/nvme1n1 can swap across boots.
          # Inspect `ls -l /dev/disk/by-id/nvme-*` in the Live ISO and replace with Disk 0's exact
          # non-partition ID (NOT Windows Disk 1!) before running disko.
          device = "/dev/disk/by-id/nvme-ADATA_FALCON_2L02291K6DFL";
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
                        swap.swapfile.size = "24G";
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
