{
  flake.modules.nixos.fish = {
    # Registers fish in /etc/shells and generates system_fish-completions
    programs.fish.enable = true;
  };

  flake.modules.homeManager.fish =
    {
      osConfig,
      lib,
      pkgs,
      ...
    }:
    let
      clearSeq = "printf '\\033[2J\\033[3J\\033[1;1H'";
      starshipBin = lib.getExe pkgs.starship;
      ezaBin = lib.getExe pkgs.eza;
      krabbyBin = lib.getExe pkgs.krabby;
      nixYourShellBin = lib.getExe pkgs.nix-your-shell;
      zoxideBin = lib.getExe pkgs.zoxide;
    in
    {
      programs.fish = {
        enable = true;

        shellAliases = {
          clear = clearSeq;
        };

        interactiveShellInit =
          # fish
          ''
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
          '';
      };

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
