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
      ezaPkg = flakeConfig.flake.packages.${pkgs.stdenv.hostPlatform.system}.eza;
      ezaBin = lib.getExe' ezaPkg "eza";
      krabbyBin = lib.getExe pkgs.krabby;
      nixYourShellBin = lib.getExe pkgs.nix-your-shell;
      zoxideBin = lib.getExe pkgs.zoxide;
    in
    {
      imports = [ wlib.wrapperModules.fish ];

      runtimePkgs = [ pkgs.zoxide ];

      # Keep normal config/completion discovery active alongside --init-command
      flags."--no-config" = false;

      shellAliases = {
        clear = clearSeq;
      };

      configFile.content =
        # fish
        ''
          if status is-interactive
            function fish_greeting
              if test "$TERM" != "linux"
                ${krabbyBin} random --no-title --no-mega --no-gmax
              end
            end

            # Ensure NixOS system and user profile completions are discovered
            for dir in /run/current-system/sw/share/fish/vendor_completions.d /etc/profiles/per-user/$USER/share/fish/vendor_completions.d
              if test -d "$dir"; and not contains -- "$dir" $fish_complete_path
                set -ga fish_complete_path "$dir"
              end
            end

            ${nixYourShellBin} fish | source

            ${zoxideBin} init fish | source

            function starship_transient_prompt_func
              set -l last_status $status
              ${starshipBin} module character --status $last_status
            end

            if test "$TERM" != "linux"
              ${starshipBin} init fish | source
              if functions -q enable_transience
                enable_transience
              end
            end

            function ls --wraps=eza --description="List contents with eza or ls fallback"
              if test "$TERM" != "linux"
                ${ezaBin} --icons=auto $argv
              else
                command ls $argv
              end
            end

            function ssh --wraps=ssh --description="Use kitten ssh in Kitty"
              if test "$TERM" = "xterm-kitty"
                kitten ssh $argv
              else
                command ssh $argv
              end
            end
          end
        '';
    };

  flake.modules.nixos.fish =
    { pkgs, ... }:
    {
      imports = [
        flakeConfig.flake.wrappers.fish.install
      ];

      # Registers fish in /etc/shells and generates system_fish-completions
      programs.fish = {
        enable = true;
        package = flakeConfig.flake.packages.${pkgs.stdenv.hostPlatform.system}.fish;
      };

      wrappers.fish.enable = true;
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
        nix-your-shell
        zoxide
        krabby
      ];

      home.persistence."/persist" = lib.mkIf osConfig.dendrix.hasImpermanence {
        directories = [
          ".local/share/fish"
          ".local/share/zoxide"
        ];
      };
    };
}
