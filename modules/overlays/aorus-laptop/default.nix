{
  # 1. Flake Overlay: This is what NixOS hosts will import
  # We use kernelPackagesExtensions so it dynamically builds against whatever kernel the host uses.
  flake.overlays.aorus-laptop = _final: prev: {
    kernelPackagesExtensions = prev.kernelPackagesExtensions ++ [
      (finalKernelPackages: _: {
        aorus-laptop = finalKernelPackages.callPackage ./_package.nix { };
      })
    ];
  };

  # 2. PerSystem Package: This is just for `nix build .#aorus-laptop`
  perSystem = { pkgs, ... }: {
    packages.aorus-laptop = pkgs.linuxPackages.callPackage ./_package.nix { };
  };
}
