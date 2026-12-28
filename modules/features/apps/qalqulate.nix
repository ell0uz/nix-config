{
  flake.modules.homeManager.qalculate = { pkgs, ... }: {
    programs.qalculate = {
      enable = true;
      package = pkgs.qalculate-qt;
      settings = {
        General = {
          colorize = 1;
          precision = 10;
          save_mode_on_exit = 0;
          save_definitions_on_exit = 0;
          ignore_locale = 0;
          allow_multiple_instances = 1;
        };

        Mode = {
          angle_unit = 1;
          number_base = 10;
          calculate_as_you_type = 1;
          min_deci = 0;
          max_deci = -1;
          use_unit_prefixes = 1;
          auto_post_conversion = 3;
          approximation = 1;
          update_exchange_rates = 1;
        };
      };
    };
  };
}
