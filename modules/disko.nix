{ inputs, lib, ... }:
let
  # Host-to-hardware registry. Add new hosts with their exact /dev/disk/by-id/ path.
  hostDisks = {
    umbreon = {
      device = "/dev/disk/by-id/nvme-ADATA_FALCON_2L02291K6DFL";
      swapSize = "24G";
    };
  };

  # Pure Disko GPT + LUKS2 + Btrfs layout builder (no NixOS options mixed in).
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
in
{
  imports = [
    inputs.disko.flakeModules.default
  ];

  # Generates `flake.diskoConfigurations.<host>` for each host in `hostDisks`.
  # WARNING: Initial provisioning wipes the target drive. See docs/provisioning.md first.
  flake.diskoConfigurations = lib.mapAttrs (
    hostName: spec:
    mkLuksBtrfsDisko (
      spec
      // {
        inherit hostName;
      }
    )
  ) hostDisks;

  # Simple check: verifies every host in `hostDisks` has a valid, unique /dev/disk/by-id/ layout.
  perSystem =
    { pkgs, ... }:
    {
      checks.disko-layouts =
        let
          devices = lib.mapAttrsToList (
            hostName: spec:
            let
              actual = inputs.self.diskoConfigurations.${hostName}.disko.devices.disk.nixos.device;
            in
            assert lib.assertMsg (actual == spec.device) "Device mismatch for ${hostName}";
            actual
          ) hostDisks;
          uniqueDevices = lib.unique devices;
        in
        assert lib.assertMsg (
          builtins.length devices == builtins.length uniqueDevices
        ) "Duplicate Disko target device detected across hosts!";
        pkgs.runCommand "disko-layouts-check" { } ''
          echo "Verified ${toString (builtins.length devices)} unique host disk layout(s)."
          touch $out
        '';
    };
}
