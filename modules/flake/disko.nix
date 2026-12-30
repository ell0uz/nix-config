{ inputs, lib, ... }:
let
  mkLuksBtrfsDisko = import ../_lib/mkluksbtrfsdisko.nix { inherit lib; };
  mkDualDisko = import ../_lib/mkdualdisko.nix { inherit lib; };
  mkDiskoOutputs = import ../_lib/mkdiskooutputs.nix {
    inherit inputs lib;
    defaultBuilder = mkLuksBtrfsDisko;
  };
in
mkDiskoOutputs {
  umbreon = {
    mkDisko = mkDualDisko;
    devices = [
      "/dev/disk/by-id/nvme-SX8200PNP-512GT-S_2K502L1G1ERY" # Primary: Btrfs OS + Impermanence
      "/dev/disk/by-id/nvme-ADATA_FALCON_2L02291K6DFL" # Secondary: XFS /data
    ];

    swapSize = "24G";
  };

}
