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
      sops = {
        defaultSopsFile = "${mysecrets}/secrets.yaml";
        # On impermanent hosts, read directly from /persist (mounted neededForBoot)
        # so user-password decryption works during Stage 2 before Home Manager mounts.
        # Native SSH recipients; sshKeyPaths would convert the key to age and never match
        age.sshKeyFile = sshKeyPath;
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
      # Pin GitHub's official Ed25519 host key for strict SSH verification when fetching mysecrets
      programs.ssh.knownHosts."github.com" = {
        publicKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOMqqnkVzrm0SdG6UOoqKLsabgH5C9okWi0dh2l9GKJl";
      };

      # The sops CLI decrypts with ~/.ssh/id_ed25519 by default
      environment.systemPackages = [ pkgs.sops ];
    };
}
