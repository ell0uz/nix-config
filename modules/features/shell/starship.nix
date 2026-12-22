{
  flake.modules.nixos.starship =
    { pkgs, ... }:
    {
      environment.systemPackages = [ pkgs.starship ];
    };

  flake.modules.homeManager.starship =
    {
      config,
      osConfig,
      lib,
      ...
    }:
    let
      colors = config.lib.stylix.colors.withHashtag;
    in
    {
      programs.starship = {
        enable = true;

        settings = {
          add_newline = false;

          format = ''
            $cmd_duration $directory$git_branch
              $character'';

          fill = {
            symbol = "-";
            style = "fg:${colors.base03}";
          };

          character = {
            success_symbol = "[ ](bold fg:${colors.base0B})";
            error_symbol = "[ ](bold fg:${colors.base08})";
          };

          package.disabled = true;

          git_branch = {
            style = "bg:${colors.base02}";
            symbol = "󰘬";
            truncation_length = 12;
            truncation_symbol = "";
            format = " 󰜥 [](bold fg:${colors.base02})[$symbol $branch(:$remote_branch)](fg:${colors.base05} bg:${colors.base02})[ ](bold fg:${colors.base02})";
          };

          git_commit = {
            commit_hash_length = 4;
            tag_symbol = " ";
          };

          git_state = {
            format = "[\\($state( $progress_current of $progress_total)\\)]($style) ";
            cherry_pick = "[🍒 PICKING](bold red)";
          };

          git_status = {
            conflicted = " 🏳 ";
            ahead = " 🏎💨 ";
            behind = " 😰 ";
            diverged = " 😵 ";
            untracked = " 🤷 ‍";
            stashed = " 📦 ";
            modified = " 📝 ";
            staged = "[++\\($count\\)](green)";
            renamed = " ✍️ ";
            deleted = " 🗑 ";
          };

          hostname = {
            ssh_only = false;
            format = "[•$hostname](bg:${colors.base02} bold fg:${colors.base05})[](bold fg:${colors.base02})";
            trim_at = ".companyname.com";
            disabled = false;
          };

          line_break.disabled = false;

          memory_usage = {
            disabled = true;
            threshold = -1;
            symbol = " ";
            style = "bold dimmed green";
          };

          time = {
            disabled = true;
            format = "🕙[\\[ $time \\]]($style) ";
            time_format = "%T";
          };

          username = {
            style_user = "bold bg:${colors.base02} fg:${colors.base05}";
            style_root = "red bold";
            format = "[](bold fg:${colors.base02})[$user]($style)";
            disabled = false;
            show_always = true;
          };

          directory = {
            home_symbol = " ";
            read_only = "  ";
            style = "bg:${colors.base01} fg:${colors.base05}";
            truncation_length = 2;
            truncation_symbol = ".../";
            format = "[](bold fg:${colors.base01})[󰉋 → $path]($style)[](bold fg:${colors.base01})";
            substitutions = {
              "Desktop" = "  ";
              "Documents" = "  ";
              "Downloads" = "  ";
              "Music" = " 󰎈 ";
              "Pictures" = "  ";
              "Videos" = "  ";
              "GitHub" = " 󰊤 ";
            };
          };

          cmd_duration = {
            min_time = 0;
            format = "[](bold fg:${colors.base02})[󰪢 $duration](bold bg:${colors.base02} fg:${colors.base05})[](bold fg:${colors.base02})";
          };
        };
      };

      home.persistence."/persist" = lib.mkIf osConfig.dendrix.hasImpermanence {
        directories = [ ".cache/starship" ];
      };
    };
}
