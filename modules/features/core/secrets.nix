{ inputs, ... }:
{
  flake.modules.nixos.secrets =
    { pkgs, config, ... }:
    let
      inherit (inputs) mysecrets;
      sshKeyPath =
        if config.dendrix.hasImpermanence then
          "/persist/home/${config.dendrix.userName}/.ssh/id_ed25519"
        else
          "/home/${config.dendrix.userName}/.ssh/id_ed25519";
    in
    {
      age = {
        # On impermanent hosts, read directly from /persist (mounted neededForBoot)
        # so user-password decryption works during Stage 2 before Home Manager mounts.
        identityPaths = [ sshKeyPath ];
        secrets.user-password = {
          file = "${mysecrets}/user-password.age";
          mode = "0400";
          owner = "root";
          group = "root";
        };
        secrets.nix-access-token = {
          file = "${mysecrets}/nix-access-token.age";
          mode = "0440";
          owner = "root";
          group = "wheel";
        };
      };
      # Add agenix CLI for convenience
      environment.systemPackages = [
        inputs.agenix.packages.${pkgs.stdenv.hostPlatform.system}.default
      ];
    };
}
