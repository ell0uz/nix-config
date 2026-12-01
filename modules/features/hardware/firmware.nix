# Linux Firmware Updates
{
  flake.modules.nixos.firmware =
    { config, lib, ... }:
    {
      services.fwupd.enable = true;

      environment.persistence."/persist" =
        lib.mkIf (config.dendrix.hasImpermanence && !config.dendrix.isWSL)
          {
            directories = [ "/var/lib/fwupd" ];
          };
    };
}
