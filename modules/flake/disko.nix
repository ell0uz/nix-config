{ inputs, lib, ... }:
let
  mkLuksBtrfsDisko = import ../_lib/mkluksbtrfsdisko.nix { inherit lib; };
  mkLuksBtrfsRaid0Disko = import ../_lib/mkluksbtrfsraid0disko.nix { inherit lib; };
  mkDiskoOutputs = import ../_lib/mkdiskooutputs.nix {
    inherit inputs lib;
    defaultBuilder = mkLuksBtrfsDisko;
  };
in
mkDiskoOutputs {
  umbreon = {
    mkDisko = mkLuksBtrfsRaid0Disko;
    devices = [
      "/dev/disk/by-id/nvme-ADATA_FALCON_2L02291K6DFL"
      "/dev/disk/by-id/nvme-SX8200PNP-512GT-S_2K502L1G1ERY"
    ];
    swapSize = "24G";
  };
}
