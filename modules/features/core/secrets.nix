{ inputs, ... }:
{
  flake.modules.nixos.secrets =
    {
      pkgs,
      lib,
      config,
      ...
    }:
    let
      inherit (inputs) mysecrets;
      sshKeyPath =
        if config.dendrix.hasImpermanence then
          "/persist/home/${config.dendrix.userName}/.ssh/id_ed25519"
        else
          "/home/${config.dendrix.userName}/.ssh/id_ed25519";
    in
    {
      sops = {
        defaultSopsFile = "${mysecrets}/secrets.yaml";
        # On impermanent hosts, read directly from /persist (mounted neededForBoot)
        # so user-password decryption works during Stage 2 before Home Manager mounts.
        age.sshKeyPaths = [ sshKeyPath ];
        secrets.user-password = {
          # Decrypted to /run/secrets-for-users before users are created (owner is always root)
          neededForUsers = true;
          mode = "0400";
        };
        secrets.nix-access-token = {
          mode = "0440";
          owner = "root";
          group = "wheel";
        };
      };
      # Add sops and ssh-to-age CLIs for editing secrets and deriving age recipients
      environment.systemPackages = with pkgs; [
        sops
        ssh-to-age
      ];
      # Let the sops CLI decrypt with the same SSH identity sops-nix uses
      environment.sessionVariables.SOPS_AGE_KEY_CMD = "${lib.getExe pkgs.ssh-to-age} -private-key -i ${sshKeyPath}";
    };
}
