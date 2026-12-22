{
  flake.modules.nixos.eza =
    { pkgs, ... }:
    {
      environment.systemPackages = [ pkgs.eza ];
    };

  flake.modules.homeManager.eza = {
    programs.eza = {
      enable = true;
      # Custom `ls` function with fallback is defined in features/shell/fish.nix
      enableFishIntegration = false;
    };
  };
}
