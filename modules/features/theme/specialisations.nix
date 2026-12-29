{
  flake.modules.nixos.theme-specialisations =
    {
      config,
      lib,
      theme,
      ...
    }:
    lib.mkIf (!config.dendrix.isWSL) {
      specialisation = {
        dark.configuration.dendrix = {
          scheme = theme.schemes.dark;
          polarity = "dark";
        };
        light.configuration.dendrix = {
          scheme = theme.schemes.light;
          polarity = "light";
        };
      };
    };
}
