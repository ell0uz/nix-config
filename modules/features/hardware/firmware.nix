# Linux Firmware Updates
{
  flake.modules.nixos.firmware =
    { config, lib, ... }: lib.mkIf (!config.dendrix.isWSL)
    {
      services.fwupd.enable = true;

      environment.persistence."/persist" =
        lib.mkIf (config.dendrix.hasImpermanence)
          {
            directories = [ "/var/lib/fwupd" ];
          };
    };
}
