{inputs ,...}: {
  imports = [
    inputs.niri.nixosModules.niri
  ];

  flake.modules.nixos.niri = {pkgs,...}: {
    niri-flake.cache.enable = false; # CI already should cover that
    programs.niri = {
      enable = true;
      package = pkgs.niri-stable;
    };
  };
}
