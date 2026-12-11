{
  inputs,
  lib,
  defaultBuilder,
}:
hostDisks:
let
  diskoConfigs = lib.mapAttrs (
    hostName: spec:
    let
      builder = spec.mkDisko or defaultBuilder;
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

  flake.diskoConfigurations = diskoConfigs;

  flake.nixosModules = lib.mapAttrs' (
    hostName: cfg:
    lib.nameValuePair "disko-${hostName}" {
      imports = [
        inputs.disko.nixosModules.disko
        cfg
      ];
    }
  ) diskoConfigs;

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
