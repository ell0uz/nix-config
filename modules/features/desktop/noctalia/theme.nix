{ config, lib, ... }: {
  flake.wrappers.noctalia = {
    settings.theme = {
      source = "custom";
      mode = lib.mkDefault (config.dendrix.base24Meta.polarity or "dark");
      shell_mode = "follow";
      templates = {
        enable_builtin_templates = false;
        enable_community_templates = false;
      };
    };
  };
}
