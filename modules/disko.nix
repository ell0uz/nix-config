{ inputs, lib, ... }:
let
  mkLuksBtrfsDisko = import ./_lib/mkluksbtrfsdisko.nix { inherit lib; };

  # Host-to-hardware registry. Add new hosts with their exact /dev/disk/by-id/ path.
  # Specify `mkDisko` per host to swap layout builders (defaults to `mkLuksBtrfsDisko`).
  hostDisks = {
    umbreon = {
      mkDisko = mkLuksBtrfsDisko;
      device = "/dev/disk/by-id/nvme-ADATA_FALCON_2L02291K6DFL";
      swapSize = "24G";
    };
  };

  # Pre-build raw disko configs so both `diskoConfigurations` and `nixosModules` share them.
  diskoConfigs = lib.mapAttrs (
    hostName: spec:
    let
      builder = spec.mkDisko or mkLuksBtrfsDisko;
      builderArgs = (builtins.removeAttrs spec [ "mkDisko" ]) // {
        inherit hostName;
      };
    in
    builder builderArgs
  ) hostDisks;
in
{
  imports = [
    inputs.disko.flakeModules.default
  ];

  # Generates `flake.diskoConfigurations.<host>` for CLI provisioning (`disko-install` / `disko`).
  # WARNING: Initial provisioning wipes the target drive. See docs/provisioning.md first.
  flake.diskoConfigurations = diskoConfigs;

  # Generates `flake.nixosModules.disko-<host>` for direct import into NixOS host configurations.
  flake.nixosModules = lib.mapAttrs' (
    hostName: cfg:
    lib.nameValuePair "disko-${hostName}" {
      imports = [
        inputs.disko.nixosModules.disko
        cfg
      ];
    }
  ) diskoConfigs;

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
