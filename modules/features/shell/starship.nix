{ config, lib, ... }:
let
  flakeConfig = config;

  b24 = import ../../_lib/dendrix-base24.nix { inherit lib; };

  renderSettings =
    c:
    let
      inkOn =
        bgHex:
        "#${
          b24.bestInk bgHex [
            c.base00
            c.base05
            c.base07
          ]
        }";
      g_mid = "#${c.base03}";
      g_light = "#${c.base06}";
      g_light_fg = inkOn c.base06;
      g_lightest = "#${c.base07}";
      g_lightest_fg = inkOn c.base07;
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
        format = " 󰜥 [](bold fg:${g_light})[$symbol $branch(:$remote_branch)](fg:${g_light_fg} bg:${g_light})[ ](bold fg:${g_light})";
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
        format = "[•$hostname](bg:${g_light} bold fg:${g_light_fg})[](bold fg:${g_light})";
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
        style_user = "bold bg:${g_light} fg:${g_light_fg}";
        style_root = "red bold";
        format = "[](bold fg:${g_light})[$user]($style)";
        disabled = false;
        show_always = true;
      };

      directory = {
        home_symbol = " ";
        read_only = "  ";
        style = "bg:${g_lightest} fg:${g_lightest_fg}";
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
        format = "[](bold fg:${g_light})[󰪢 $duration](bold bg:${g_light} fg:${g_light_fg})[](bold fg:${g_light})";
      };
    };

  starship =
    { config, ... }@args:
    let
      sysConfig = args.osConfig or config;
    in
    {
      imports = [
        flakeConfig.flake.wrappers.starship.install
      ];

      wrappers.starship = {
        enable = true;
        settings = renderSettings sysConfig.dendrix.colors;
      };
    };
in
{
  flake.wrappers.starship =
    { wlib, ... }:
    {
      imports = [ wlib.wrapperModules.starship ];

      settings = lib.mapAttrsRecursive (_: lib.mkDefault) (renderSettings config.dendrix.colors);
    };

  flake.modules.nixos.starship = starship;

  flake.modules.homeManager.starship =
    {
      config,
      lib,
      osConfig,
      ...
    }@args:
    (starship args)
    // {
      home.persistence."/persist" = lib.mkIf osConfig.dendrix.hasImpermanence {
        directories = [ ".cache/starship" ];
      };
    };
}
