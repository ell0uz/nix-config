# User account aspect - creates primary user with wheel access
{ inputs, ... }: {
  flake.modules.nixos.users =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      users = {
        mutableUsers = false;
        # Set default root user
        users.root.hashedPasswordFile = config.sops.secrets.user-password.path or null;
        # User is mandatory - create with dendrix username option
        users.${config.dendrix.userName} = {
          isNormalUser = true;
          group = "users";
          extraGroups = [ "wheel" ];
          shell =
            lib.mkIf config.wrappers.fish.enable
              inputs.self.packages.${pkgs.stdenv.hostPlatform.system}.fish;
          hashedPasswordFile = config.sops.secrets.user-password.path or null;
        };
      };
    };
}
