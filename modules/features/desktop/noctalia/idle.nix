{
  flake.wrappers.noctalia = {
    settings.idle = {
      behavior = {
        lock = {
          action = "lock";
          enabled = true;
          timeout = 300.0;
        };
        "lock-and-suspend" = {
          action = "lock_and_suspend";
          enabled = true;
          timeout = 450.0;
        };
        "screen-off" = {
          action = "screen_off";
          enabled = true;
          timeout = 330.0;
        };
      };
      behavior_order = [
        "lock"
        "screen-off"
        "lock-and-suspend"
      ];
    };
  };
}
