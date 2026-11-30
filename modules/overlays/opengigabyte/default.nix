{
  # 1. Flake Overlay: This is what NixOS hosts will import
  # We use kernelPackagesExtensions so it dynamically builds against whatever kernel the host uses.
  flake.overlays.opengigabyte = _final: prev: {
    kernelPackagesExtensions = prev.kernelPackagesExtensions ++ [
      (finalKernelPackages: _: {
        opengigabyte = finalKernelPackages.callPackage ./_package.nix { };
      })
    ];
  };

  # 2. PerSystem Package: This is just for `nix build .#opengigabyte`
  perSystem = { pkgs, ... }: {
    packages.opengigabyte = pkgs.linuxPackages.callPackage ./_package.nix { };
  };
}
