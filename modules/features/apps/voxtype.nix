{
  flake.modules.homeManager.voxtype =
    {
      pkgs,
      osConfig,
      lib,
      ...
    }:
    lib.mkIf (!osConfig.dendrix.isWSL) {
      home.packages = [ pkgs.voxtype-vulkan ];
      home.persistence."/persist" = {
        directories = [
          ".config/voxtype"
          ".local/share/voxtype"
        ];
      };
    };
}
