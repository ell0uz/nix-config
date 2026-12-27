# System utilities aspect
_: {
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
      nvtop
      jq
      ffmpeg
      duf
    ];
  };
}
