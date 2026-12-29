{ config, lib, ... }:
let
  flakeConfig = config;

  # eza theme.yml: #RRGGBB (with #), nested sections, each entry a style set.
  renderTheme =
    c:
    let
      h = n: "#${c.${n}}";
    in
    {
      colourful = true;

      filekinds = {
        normal = {
          foreground = h "base05";
        };
        directory = {
          foreground = h "base0D";
        };
        symlink = {
          foreground = h "base0C";
        };
        pipe = {
          foreground = h "base03";
        };
        block_device = {
          foreground = h "base0A";
        };
        char_device = {
          foreground = h "base0A";
        };
        socket = {
          foreground = h "base03";
        };
        special = {
          foreground = h "base0E";
        };
        executable = {
          foreground = h "base0B";
        };
        mount_point = {
          foreground = h "base0C";
        };
      };

      perms = {
        user_read = {
          foreground = h "base0C";
        };
        user_write = {
          foreground = h "base0E";
        };
        user_execute_file = {
          foreground = h "base0B";
        };
        user_execute_other = {
          foreground = h "base0B";
        };
        group_read = {
          foreground = h "base0C";
        };
        group_write = {
          foreground = h "base09";
        };
        group_execute = {
          foreground = h "base0B";
        };
        other_read = {
          foreground = h "base0C";
        };
        other_write = {
          foreground = h "base08";
        };
        other_execute = {
          foreground = h "base0B";
        };
        special_user_file = {
          foreground = h "base08";
        };
        special_other = {
          foreground = h "base08";
        };
        attribute = {
          foreground = h "base03";
        };
      };

      size = {
        major = {
          foreground = h "base0C";
        };
        minor = {
          foreground = h "base0E";
        };
        number_byte = {
          foreground = h "base05";
        };
        number_kilo = {
          foreground = h "base0C";
        };
        number_mega = {
          foreground = h "base0C";
        };
        number_giga = {
          foreground = h "base09";
        };
        number_huge = {
          foreground = h "base08";
        };
        unit_byte = {
          foreground = h "base05";
        };
        unit_kilo = {
          foreground = h "base0C";
        };
        unit_mega = {
          foreground = h "base0C";
        };
        unit_giga = {
          foreground = h "base09";
        };
        unit_huge = {
          foreground = h "base08";
        };
      };

      users = {
        user_you = {
          foreground = h "base0D";
        };
        user_root = {
          foreground = h "base0E";
        };
        user_other = {
          foreground = h "base0C";
        };
        group_yours = {
          foreground = h "base0C";
        };
        group_root = {
          foreground = h "base0E";
        };
        group_other = {
          foreground = h "base05";
        };
      };

      links = {
        normal = {
          foreground = h "base0C";
        };
        multi_link_file = {
          foreground = h "base0C";
        };
      };

      git = {
        new = {
          foreground = h "base0B";
        };
        modified = {
          foreground = h "base0E";
        };
        deleted = {
          foreground = h "base08";
        };
        renamed = {
          foreground = h "base0C";
        };
        typechange = {
          foreground = h "base0C";
        };
        ignored = {
          foreground = h "base03";
        };
        conflicted = {
          foreground = h "base09";
        };
      };

      git_repo = {
        branch_main = {
          foreground = h "base03";
        };
        branch_other = {
          foreground = h "base0C";
        };
        git_clean = {
          foreground = h "base02";
        };
        git_dirty = {
          foreground = h "base0E";
        };
      };
    };

  eza =
    { config, ... }@args:
    let
      sysConfig = args.osConfig or config;
    in
    {
      imports = [
        flakeConfig.flake.wrappers.eza.install
      ];

      wrappers.eza = {
        enable = true;
        theme = renderTheme sysConfig.dendrix.colors;
      };
    };
in
{
  flake.wrappers.eza =
    { wlib, ... }:
    {
      imports = [ wlib.wrapperModules.eza ];

      addFlag = [
        "--icons"
        "--group-directories-first"
        "--classify"
        "--hyperlink"
        "--no-quotes"
        "--short-nix"
        "--smart-group"
      ];

      theme = lib.mkDefault (renderTheme config.dendrix.colors);
    };

  flake.modules.nixos.eza = eza;
  flake.modules.homeManager.eza = eza;
}
