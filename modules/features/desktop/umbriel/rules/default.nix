{
  flake.modules.homeManager.umbriel =
    { lib, ... }:
    {
      # Must stay before app-specific rules so opt-in blur rules override it.
      programs.umbriel.settings.window_rule = lib.mkBefore [
        {
          blur = false;
        }
      ];
    };
}
