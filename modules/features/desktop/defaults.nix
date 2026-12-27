{
  flake.modules.homeManager.defaults = {
    xdg.mimeApps = {
      enable = true;
      defaultApplications = {
        "text/html" = "librewolf.desktop";
        "x-scheme-handler/http" = "librewolf.desktop";
        "x-scheme-handler/https" = "librewolf.desktop";
        "x-scheme-handler/about" = "librewolf.desktop";
        "x-scheme-handler/unknown" = "librewolf.desktop";
        "application/pdf" = "librewolf.desktop";

        "text/plain" = "codium.desktop";
        "x-scheme-handler/vscode" = "codium-url-handler.desktop";
        "x-scheme-handler/tg" = "com.ayugram.desktop.desktop";
      };
      associations.added = {
        "application/pdf" = [ "librewolf.desktop" ];
      };
    };
  };
}
