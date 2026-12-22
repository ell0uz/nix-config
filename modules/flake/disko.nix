{ inputs, lib, ... }:
let
  mkLuksBtrfsDisko = import ../_lib/mkluksbtrfsdisko.nix { inherit lib; };
  mkDiskoOutputs = import ../_lib/mkdiskooutputs.nix {
    inherit inputs lib;
    defaultBuilder = mkLuksBtrfsDisko;
  };
in
mkDiskoOutputs {
  umbreon = {
    mkDisko = mkLuksBtrfsDisko;
    device = "/dev/disk/by-id/nvme-ADATA_FALCON_2L02291K6DFL";
    swapSize = "24G";
  };
}
