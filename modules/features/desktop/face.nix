{ config, ... }:
let
  flakeConfig = config;

  mkAvatar =
    pkgs:
    pkgs.fetchurl {
      url = "https://github.com/${flakeConfig.identity.git.name}.png";
      # nix store prefetch-file https://github.com/<username>.png
      hash = "sha256-WT8ZiyiBm4KgKuTsIcsh17wR1kpp0NHcAzxCr9Uvm74=";
    };
in
{
  flake.modules.homeManager.face =
    {
      lib,
      osConfig,
      pkgs,
      ...
    }:
    let
      avatar = mkAvatar pkgs;
    in
    lib.mkIf (!osConfig.dendrix.isWSL) {
      home.file.".face".source = avatar;
      home.file.".face.icon".source = avatar;
      home.file.".face.png".source = avatar;
    };

  flake.modules.nixos.face =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      d = config.dendrix;
      avatar = mkAvatar pkgs;
    in
    lib.mkIf (!d.isWSL) {
      systemd.tmpfiles.rules = [
        "f+ /var/lib/AccountsService/users/${d.userName} 0600 root root - [User]\\nIcon=/var/lib/AccountsService/icons/${d.userName}\\n"
        "L+ /var/lib/AccountsService/icons/${d.userName} - - - - ${avatar}"
      ];
    };
}
