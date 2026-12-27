{ config, ... }:
let
  flakeConfig = config;

  # Map the original ANSI 256 gray codes to dendrix palette slots:
  #   235 → base00, 240 → base02, 243/244/245 → base03,
  #   252 → base06, 255 → base07
  renderSettings =
    c:
    let
      g_darkest = "#${c.base00}"; # was fg:235
      g_dark = "#${c.base02}"; # was fg:240
      g_mid = "#${c.base03}"; # was fg:243 / fg:244 / fg:245
      g_light = "#${c.base06}"; # was bg:252
      g_lightest = "#${c.base07}"; # was bg:255
    in
    {
      add_newline = false;

      format = ''
        $cmd_duration $directory$git_branch
          $character'';

      fill = {
        symbol = "-";
        style = "fg:${g_mid}";
      };

      character = {
        success_symbol = "[ ](bold fg:${g_mid})";
        error_symbol = "[ ](bold fg:${g_mid})";
      };

      package.disabled = true;

      git_branch = {
        style = "bg:${g_light}";
        symbol = "󰘬";
        truncation_length = 12;
        truncation_symbol = "";
        format = " 󰜥 [](bold fg:${g_light})[$symbol $branch(:$remote_branch)](fg:${g_darkest} bg:${g_light})[ ](bold fg:${g_light})";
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
        format = "[•$hostname](bg:${g_light} bold fg:${g_darkest})[](bold fg:${g_light})";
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
        style_user = "bold bg:${g_light} fg:${g_darkest}";
        style_root = "red bold";
        format = "[](bold fg:${g_light})[$user]($style)";
        disabled = false;
        show_always = true;
      };

      directory = {
        home_symbol = " ";
        read_only = "  ";
        style = "bg:${g_lightest} fg:${g_dark}";
        truncation_length = 2;
        truncation_symbol = ".../";
        format = "[](bold fg:${g_lightest})[󰉋 → $path]($style)[](bold fg:${g_lightest})";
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
        format = "[](bold fg:${g_light})[󰪢 $duration](bold bg:${g_light} fg:${g_darkest})[](bold fg:${g_light})";
      };
    };

  starship = {
    imports = [
      flakeConfig.flake.wrappers.starship.install
    ];

    wrappers.starship.enable = true;
  };
in
{
  flake.wrappers.starship =
    { wlib, ... }:
    {
      imports = [ wlib.wrapperModules.starship ];

      settings = renderSettings config.dendrix.colors;
    };

  flake.modules.nixos.starship = starship;

  flake.modules.homeManager.starship =
    { lib, osConfig, ... }:
    starship
    // {
      home.persistence."/persist" = lib.mkIf osConfig.dendrix.hasImpermanence {
        directories = [ ".cache/starship" ];
      };
    };
}
