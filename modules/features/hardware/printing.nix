{
  flake.modules.nixos.printing =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    lib.mkIf (!config.dendrix.isWSL) {
      services.avahi = {
        enable = true;
        nssmdns4 = true;
        openFirewall = true;
      };

      services.printing = {
        enable = true;
        drivers = with pkgs; [
          cups-filters
          cups-browsed
        ];
      };

      # Auto-discover USB printers that support IPP-over-USB
      services.ipp-usb.enable = true;

      users.users.${config.dendrix.userName}.extraGroups = [ "lpadmin" ];

      environment.systemPackages = with pkgs; [
        system-config-printer
      ];

      # Persist CUPS runtime state and SSL certs without shadowing NixOS-managed cupsd.conf
      environment.persistence."/persist" = lib.mkIf config.dendrix.hasImpermanence {
        directories = [
          "/var/lib/cups"
          "/etc/cups/ssl"
        ];
      };
    };
}
