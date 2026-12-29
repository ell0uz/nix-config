{ config, lib, ... }:
let
  themeName = "dendrix";

  renderTheme =
    c:
    let
      h = n: "#${c.${n}}";
    in
    ''
      theme[main_bg]=${h "base00"}
      theme[main_fg]=${h "base05"}
      theme[title]=${h "base0E"}
      theme[hi_fg]=${h "base0D"}
      theme[selected_bg]=${h "base02"}
      theme[selected_fg]=${h "base06"}
      theme[inactive_fg]=${h "base03"}
      theme[graph_text]=${h "base05"}
      theme[meter_bg]=${h "base02"}
      theme[proc_misc]=${h "base0E"}
      theme[cpu_box]=${h "base0D"}
      theme[mem_box]=${h "base0B"}
      theme[net_box]=${h "base0E"}
      theme[proc_box]=${h "base0C"}
      theme[div_line]=${h "base03"}
      theme[temp_start]=${h "base0D"}
      theme[temp_mid]=${h "base0A"}
      theme[temp_end]=${h "base08"}
      theme[cpu_start]=${h "base0D"}
      theme[cpu_mid]=${h "base0A"}
      theme[cpu_end]=${h "base08"}
      theme[free_start]=${h "base0B"}
      theme[free_mid]=${h "base0A"}
      theme[free_end]=${h "base08"}
      theme[cached_start]=${h "base0C"}
      theme[cached_mid]=${h "base0B"}
      theme[cached_end]=${h "base08"}
      theme[available_start]=${h "base0A"}
      theme[available_mid]=${h "base08"}
      theme[available_end]=${h "base08"}
      theme[used_start]=${h "base0B"}
      theme[used_mid]=${h "base08"}
      theme[used_end]=${h "base08"}
      theme[download_start]=${h "base0C"}
      theme[download_mid]=${h "base0A"}
      theme[download_end]=${h "base08"}
      theme[upload_start]=${h "base0E"}
      theme[upload_mid]=${h "base0A"}
      theme[upload_end]=${h "base08"}
      theme[process_start]=${h "base0B"}
      theme[process_mid]=${h "base0A"}
      theme[process_end]=${h "base08"}
    '';
in
{
  flake.wrappers.btop =
    { wlib, ... }:
    {
      imports = [ wlib.wrapperModules.btop ];

      settings = {
        vim_keys = true;
        color_theme = themeName;
        update_ms = 1000;
      };

      themes.${themeName} = lib.mkDefault (renderTheme config.dendrix.colors);
    };

  flake.modules.homeManager.btop =
    { osConfig, ... }:
    {
      imports = [
        config.flake.wrappers.btop.install
      ];

      wrappers.btop.enable = true;
      wrappers.btop.themes.${themeName} = renderTheme osConfig.dendrix.colors;
    };
}
