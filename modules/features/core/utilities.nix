# System utilities aspect
{ inputs, ... }: {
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
      wl-clipboard-rs
      p7zip
      unzip
      inputs.self.packages.${pkgs.stdenv.hostPlatform.system}.nick
    ];
  };
}
