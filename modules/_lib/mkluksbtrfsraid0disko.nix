{ lib }:
{
  hostName,
  devices,
  swapSize ? "24G",
}:
assert lib.assertMsg (
  builtins.length devices >= 2
) "RAID 0 for ${hostName} requires at least 2 devices.";
assert lib.assertMsg (builtins.all (
  d: lib.hasPrefix "/dev/disk/by-id/" d
) devices) "All Disko devices for ${hostName} must use deterministic /dev/disk/by-id/ paths.";
let
  indexedDevices = lib.imap0 (idx: device: { inherit idx device; }) devices;

  mkDisk =
    { idx, device }:
    let
      isPrimary = idx == 0;
    in
    lib.nameValuePair "nixos-${toString idx}" {
      type = "disk";
      inherit device;
      content = {
        type = "gpt";
        partitions =
          (lib.optionalAttrs isPrimary {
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
          })
          // {
            raid = {
              name = "raid-${toString idx}";
              size = "100%";
              content = {
                type = "mdraid";
                name = "nixos";
              };
            };
          };
      };
    };
in
{
  boot.swraid.enable = true;

  disko.devices = {
    disk = builtins.listToAttrs (map mkDisk indexedDevices);
    mdadm = {
      nixos = {
        type = "mdadm";
        level = 0;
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
                  "compress=zstd:1"
                  "noatime"
                ];
              };
              "/@nix" = {
                mountpoint = "/nix";
                mountOptions = [
                  "compress=zstd:1"
                  "noatime"
                ];
              };
              "/@persist" = {
                mountpoint = "/persist";
                mountOptions = [
                  "compress=zstd:1"
                  "noatime"
                ];
              };
              "/@log" = {
                mountpoint = "/var/log";
                mountOptions = [
                  "compress=zstd:1"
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
}
