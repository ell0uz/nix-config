{
  flake.modules.homeManager.jujutsu = {
    programs.jujutsu = {
      enable = true;
      settings = {
        user = {
          name = "ell0uz";
          email = "ell@ell0.uz";
        };
      };
    };
  };
}
