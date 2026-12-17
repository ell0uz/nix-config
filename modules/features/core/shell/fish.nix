{ config, ... }:
let
  flakeConfig = config;
  clearSeq = "printf '\\033[2J\\033[3J\\033[1;1H'";
in
{
  flake.wrappers.fish =
    {
      wlib,
      lib,
      pkgs,
      ...
    }:
    let
      starshipPkg = flakeConfig.flake.packages.${pkgs.stdenv.hostPlatform.system}.starship;
      starshipBin = lib.getExe' starshipPkg "starship";
    in
    {
      imports = [ wlib.wrapperModules.fish ];

      shellAliases = {
        clear = clearSeq;
      };

      configFile.content = ''
        if status is-interactive
          set fish_greeting

          function starship_transient_prompt_func
            ${starshipBin} module character
          end

          if test "$TERM" != "linux"
            ${starshipBin} init fish | source
            if functions -q enable_transience
              enable_transience
            end
            alias ls 'eza --icons=auto'
          end

          if test "$TERM" = "xterm-kitty"
            alias ssh 'kitten ssh'
          end
        end
      '';
    };

  flake.modules.nixos.fish =
    { pkgs, ... }:
    {
      # Required so users.users.<name>.shell assertions and /etc/shells accept fish
      programs.fish.enable = true;

      environment.systemPackages = with pkgs; [
        eza
      ];
    };

  flake.modules.homeManager.fish =
    {
      osConfig,
      lib,
      pkgs,
      ...
    }:
    {
      imports = [
        flakeConfig.flake.wrappers.fish.install
      ];

      wrappers.fish.enable = true;

      home.packages = with pkgs; [
        eza
      ];

      home.persistence."/persist" = lib.mkIf osConfig.dendrix.hasImpermanence {
        directories = [ ".local/share/fish" ];
      };
    };
}
