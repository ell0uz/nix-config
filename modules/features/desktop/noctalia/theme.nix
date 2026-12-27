{
  flake.wrappers.noctalia = {
    settings.theme = {
      source = "custom";
      mode = "dark";
      shell_mode = "follow";
      templates = {
        enable_builtin_templates = false;
        enable_community_templates = false;
      };
    };
  };
}
