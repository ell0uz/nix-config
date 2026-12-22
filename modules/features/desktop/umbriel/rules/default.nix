{
  flake.wrappers.umbriel =
    { lib, ... }:
    {
      # Must stay before app-specific rules so opt-in blur rules override it.
      settings.window_rule = lib.mkBefore [
        {
          blur = false;
        }
      ];
    };
}
