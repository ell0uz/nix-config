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
    };
}
