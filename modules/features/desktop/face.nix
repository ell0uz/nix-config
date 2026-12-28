{ ... }:
{
  flake.modules.homeManager.face =
    {
      config,
      lib,
      osConfig,
      pkgs,
      ...
    }:
    let
      d = osConfig.dendrix;
      username = d.git.name;

      # Replace with the SRI hash for https://github.com/<username>.png
      # (nix store prefetch-file https://github.com/<username>.png)
      avatarHash = "sha256-WT8ZiyiBm4KgKuTsIcsh17wR1kpp0NHcAzxCr9Uvm74=";
    in
    lib.mkIf (!d.isWSL) {
      home.file.".face".source = pkgs.fetchurl {
        url = "https://github.com/${username}.png";
        hash = avatarHash;
      };

      home.persistence."/persist" = lib.mkIf d.hasImpermanence {
        files = [ ".face" ];
      };
    };
}