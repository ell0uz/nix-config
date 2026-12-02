let
  key = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIJTKhcg9fqtN+tNG3fjKvxd2XV0jAaS1uaDR6Yu5hO1C";
  recoveryKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIAxQKDhgd9iBRrXr1guz3ohCtT+r6r5/pGOT55GP2Zlo";
in
{
  "mpassword.age".publicKeys = [
    key
    recoveryKey
  ];
  "nix-access-token.age".publicKeys = [
    key
    recoveryKey
  ];
}
