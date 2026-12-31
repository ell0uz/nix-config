{ config, lib, ... }:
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

  mkFishConfig =
    {
      colors,
      starshipBin,
      ezaBin,
      fastfetchExe,
      nixYourShellBin,
      zoxideBin,
      direnvBin,
    }:
    # fish
    ''
      if status is-interactive
        ${renderFishColors colors}

        function fish_greeting
          if test "$TERM" = "linux" -o "$TERM" = "dumb"
            return
          end

          # Query actual terminal pty dimensions (fallback to 0 if uninitialized)
          set -l cols (tput cols 2>/dev/null; or echo 0)
          set -l lines (tput lines 2>/dev/null; or echo 0)

          # 1. Too small for even text-only fastfetch (e.g., short horizontal split or uninitialized pty)
          if test "$cols" -lt 60 -o "$lines" -lt 18
            return
          end

          # 2. Full logo only when both width >= 115 AND height >= 28 (and outside Zellij if Kitty logo is used)
          if test "$cols" -ge 115 -a "$lines" -ge 28; and not set -q ZELLIJ
            ${fastfetchExe}
          else
            # 3. Medium pane or inside Zellij: compact text-only output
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

        ${direnvBin} hook fish | source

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
      inherit (pkgs.stdenv.hostPlatform) system;
      starshipPkg = flakeConfig.flake.packages.${system}.starship;
      ezaPkg = flakeConfig.flake.packages.${system}.eza;
      fastfetchPkg = flakeConfig.flake.packages.${system}.fastfetch;
      direnvPkg = flakeConfig.flake.packages.${system}.direnv;
    in
    {
      imports = [ wlib.wrapperModules.fish ];

      runtimePkgs = [ pkgs.zoxide ];

      flags."--no-config" = false;

      shellAliases = {
        clear = clearSeq;
      };

      configFile.content = lib.mkDefault (mkFishConfig {
        colors = flakeConfig.dendrix.colors;
        starshipBin = lib.getExe' starshipPkg "starship";
        ezaBin = lib.getExe' ezaPkg "eza";
        direnvBin = lib.getExe direnvPkg;
        fastfetchExe = lib.getExe fastfetchPkg;
        nixYourShellBin = lib.getExe pkgs.nix-your-shell;
        zoxideBin = lib.getExe pkgs.zoxide;
      });
    };

  flake.modules.nixos.fish =
    { config, pkgs, ... }:
    {
      imports = [
        flakeConfig.flake.wrappers.fish.install
      ];

      # Registers fish in /etc/shells and generates system_fish-completions
      programs.fish = {
        enable = true;
        package = config.wrappers.fish.wrapper;
      };

      wrappers.fish = {
        enable = true;
        configFile.content = mkFishConfig {
          colors = config.dendrix.colors;
          starshipBin = "starship";
          ezaBin = "eza";
          fastfetchExe = "fastfetch";
          direnvBin = "direnv";
          nixYourShellBin = lib.getExe pkgs.nix-your-shell;
          zoxideBin = lib.getExe pkgs.zoxide;
        };
      };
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

      wrappers.fish = {
        enable = true;
        configFile.content = mkFishConfig {
          colors = osConfig.dendrix.colors;
          starshipBin = "starship";
          ezaBin = "eza";
          fastfetchExe = "fastfetch";
          direnvBin = "direnv";
          nixYourShellBin = lib.getExe pkgs.nix-your-shell;
          zoxideBin = lib.getExe pkgs.zoxide;
        };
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
