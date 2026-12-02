{
  flake.modules.homeManager.jjui = {
    programs.jjui = {
      enable = true;
      # Optional: customize settings if you want later
      # settings = {
      #   revisions = {
      #     template = "builtin_log_compact";
      #   };
      # };
    };
  };
}
