{ config, ... }:
let
  flakeConfig = config;
  clearSeq = "printf '\\033[2J\\033[3J\\033[1;1H'";

  # fish syntax + pager colors from dendrix palette.
  # fish accepts #RRGGBB in fish_color_* since 3.x.
  renderFishColors =
    c:
    let
      h = n: "#${c.${n}}";
    in
    ''
      set -g fish_color_normal ${h "base05"}
      set -g fish_color_command ${h "base0B"}
      set -g fish_color_param ${h "base0D"}
      set -g fish_color_comment ${h "base03"}
      set -g fish_color_keyword ${h "base0E"}
      set -g fish_color_quote ${h "base0A"}
      set -g fish_color_redirection ${h "base0C"}
      set -g fish_color_end ${h "base0E"}
      set -g fish_color_error ${h "base08"}
      set -g fish_color_escape ${h "base0C"}
      set -g fish_color_operator ${h "base0C"}
      set -g fish_color_autosuggestion ${h "base03"}
      set -g fish_color_selection --background=${h "base02"}
      set -g fish_color_search_match --background=${h "base02"}
      set -g fish_color_cwd ${h "base0D"}
      set -g fish_color_history_current --bold
      set -g fish_pager_color_prefix ${h "base0D"}
      set -g fish_pager_color_completion ${h "base05"}
      set -g fish_pager_color_description ${h "base03"}
      set -g fish_pager_color_selected_background --background=${h "base02"}
    '';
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
      fastfetchExe = lib.getExe flakeConfig.flake.packages.${pkgs.stdenv.hostPlatform.system}.fastfetch;
      nixYourShellBin = lib.getExe pkgs.nix-your-shell;
      zoxideBin = lib.getExe pkgs.zoxide;
    in
    {
      imports = [ wlib.wrapperModules.fish ];

      runtimePkgs = [ pkgs.zoxide ];

      flags."--no-config" = false;

      shellAliases = {
        clear = clearSeq;
      };

      configFile.content =
        # fish
        ''
          if status is-interactive
            ${renderFishColors config.dendrix.colors}

            function fish_greeting
              # Skip on TTY, dumb terminals, SSH, multiplexers, or IDE subshells
              if test "$TERM" = "linux" -o "$TERM" = "dumb"
                or set -q SSH_CONNECTION
                or set -q TMUX
                or set -q ZELLIJ
                or test "$TERM_PROGRAM" = "vscode"
                return
              end

              # Safely handle unset $COLUMNS (defaults to 80 if missing)
              set -l cols (set -q COLUMNS; and echo $COLUMNS; or echo 80)

              if test "$cols" -ge 115
                ${fastfetchExe}
              else
                ${fastfetchExe} --logo none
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
