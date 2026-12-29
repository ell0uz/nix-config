{
  flake.modules.nixos.networking =
    { config, lib, ... }:
    lib.mkIf (!config.dendrix.isWSL) {
      networking.networkmanager.enable = true;
      users.users.${config.dendrix.userName}.extraGroups = [ "networkmanager" ];

      # Modern nftables backend; services (Steam, LocalSend, Avahi) use openFirewall = true.
      networking.nftables.enable = true;
      networking.firewall = {
        enable = true;
        # Set to true temporarily when debugging blocked inbound traffic (`dmesg | grep 'refused packet:'`).
        logRefusedPackets = false;
      };

      environment.persistence."/persist" = lib.mkIf config.dendrix.hasImpermanence {
        directories = [
          "/etc/NetworkManager/system-connections"
          "/var/lib/NetworkManager"
        ];
      };
    };
}
