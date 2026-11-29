# System utilities aspect
{
  flake.modules.nixos.utilities = { pkgs, ... }: {
    programs.nix-index-database.comma.enable = true;
    environment.systemPackages = with pkgs; [
      curl
      wget
    ];
  };

  flake.modules.homeManager.utilities = { pkgs, ... }: {
    home.packages = with pkgs; [
      just
    ];
  };
}
