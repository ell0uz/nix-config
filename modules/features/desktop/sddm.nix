{ inputs, ... }: {
  flake.modules.nixos.sddm =
    { config, lib, ... }:
    {
      imports = [ inputs.silentSDDM.nixosModules.default ];

      config = lib.mkIf (!config.dendrix.isWSL) {
        services.displayManager.sddm = {
          enable = true;
          wayland.enable = true;
        };
        programs.silentSDDM = {
          enable = true;
          theme = "ken";
          settings = {
            wayland.compositor = "weston";
          };
        };
        services.displayManager.autoLogin = {
          enable = true;
          user = config.dendrix.userName;
        };
      };
    };
}
