# yt-dlp media downloader aspect
{ config, ... }:
let
  flakeConfig = config;
in
{
  flake.wrappers.yt-dlp =
    {
      pkgs,
      wlib,
      ...
    }:
    {
      imports = [ wlib.wrapperModules.yt-dlp ];

      runtimePkgs = [ pkgs.ffmpeg ];

      settings = {
        embed-metadata = true;
        embed-thumbnail = true;
        embed-subs = true;
        sub-langs = "en.*";
        add-chapters = true;
        format-sort = "res:1080,fps,ext:mp4:m4a";
        output = "%(title)s [%(id)s].%(ext)s";
        paths = "~/Downloads";
        no-mtime = true;
      };
    };

  flake.modules.homeManager.yt-dlp = {
    imports = [ flakeConfig.flake.wrappers.yt-dlp.install ];

    wrappers.yt-dlp.enable = true;
  };
}
