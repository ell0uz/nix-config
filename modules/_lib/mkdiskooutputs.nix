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
      builderArgs = (removeAttrs spec [ "mkDisko" ]) // {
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
          devices = lib.concatLists (
            lib.mapAttrsToList (
              hostName: spec:
              let
                cfgDisks = builtins.attrValues inputs.self.diskoConfigurations.${hostName}.disko.devices.disk;
                actualDevices = map (d: d.device) cfgDisks;
                expectedDevices = spec.devices or [ spec.device ];
              in
              assert lib.assertMsg (
                lib.lists.sort builtins.lessThan actualDevices == lib.lists.sort builtins.lessThan expectedDevices
              ) "Device mismatch for ${hostName}";
              actualDevices
            ) hostDisks
          );
          uniqueDevices = lib.unique devices;
        in
        assert lib.assertMsg (
          builtins.length devices == builtins.length uniqueDevices
        ) "Duplicate Disko target device detected across hosts!";
        pkgs.runCommand "disko-layouts-check" { } ''
          echo "Verified ${toString (builtins.length devices)} unique disk(s) across ${toString (builtins.length (builtins.attrNames hostDisks))} host(s)."
          touch $out
        '';
    };
}
