{
  inputs,
  config,
  self,
  ...
}:
let
  flakeConfig = config;

  mkMenu =
    {
      kittyExe,
      noctaliaExe,
      footExe,
      footclientExe,
      fleaExe,
      btopExe,
      cliampExe,
      cavaExe,
      nhExe,
      nickExe,
      aorusFanExe,
      aorusMuxExe,
      librewolfExe,
      ayugramExe,
      skwdWallExe,
      grimExe,
      slurpExe,
      gsrUiCliExe,
      obsidianExe,
      onlyofficeExe,
      vlcExe,
      nomacsExe,
      zathuraExe,
      localsendExe,
      qbittorrentExe,
      spotifyExe,
      sattyExe,
    }:
    let
      mkThemeSwitch =
        {
          key,
          mode,
          label,
        }:
        {
          inherit key;
          desc = "Rebuild (${mode} mode) (nh os switch)";
          cmd = ''
            ${footExe} --fullscreen -e bash -c '
              printf "\n\tSwitching to ${label}...\n\n"

              if ${nhExe} os switch --ask -s ${mode}; then
                pkill -x noctalia || pkill -x .noctalia-wrappe || true
                sleep 0.5
                setsid -f ${noctaliaExe} >/dev/null 2>&1 </dev/null

                printf "\n\tRestart foot server? (closes open windows) [y/N]: "
                read -n 1 -r ans
                printf "\n"
                if [[ "$ans" =~ ^[Yy]$ ]]; then
                  pkill -f "foot -s" || true
                  setsid -f ${footExe} -s >/dev/null 2>&1 </dev/null
                fi
              else
                printf "\n"
                read -n 1 -r -s -p "Switch failed. Press any key..."
              fi
            '
          '';
        };
    in
    [
      {
        key = "p";
        desc = "Power";
        submenu = [
          {
            key = "l";
            desc = "Lock";
            cmd = "${noctaliaExe} msg session lock";
          }
          {
            key = "s";
            desc = "Suspend";
            cmd = "${noctaliaExe} msg session lock-and-suspend";
          }
          {
            key = "h";
            desc = "Hibernate";
            cmd = "systemctl hibernate";
          }
          {
            key = "m";
            desc = "Session Menu";
            cmd = "${noctaliaExe} msg panel-toggle session";
          }
          {
            key = "r";
            desc = "Reboot";
            cmd = "systemctl reboot";
          }
          {
            key = "o";
            desc = "Poweroff";
            cmd = "systemctl poweroff";
          }
        ];
      }
      {
        key = "s";
        desc = "Capture";
        submenu = [
          {
            key = "r";
            desc = "Region Screenshot";
            cmd = "${noctaliaExe} msg screenshot-region";
          }
          {
            key = "f";
            desc = "Fullscreen Screenshot";
            cmd = "${noctaliaExe} msg screenshot-fullscreen";
          }
          {
            key = "a";
            desc = "Annotate Region (satty)";
            cmd = ''${grimExe} -g "$(${slurpExe})" - | ${sattyExe} -f -'';
          }
          {
            key = "g";
            desc = "Record Overlay (gsr-ui)";
            cmd = "${gsrUiCliExe} toggle-show";
          }
          {
            key = "c";
            desc = "Color Picker";
            cmd = "${noctaliaExe} msg color-pick";
          }
        ];
      }
      {
        key = "n";
        desc = "Noctalia";
        submenu = [
          {
            key = "l";
            desc = "Launcher";
            cmd = "${noctaliaExe} msg panel-toggle launcher";
          }
          {
            key = "c";
            desc = "Control Center";
            cmd = "${noctaliaExe} msg panel-toggle control-center";
          }
          {
            key = "n";
            desc = "Network Panel";
            cmd = "${noctaliaExe} msg panel-toggle control-center network";
          }
          {
            key = "w";
            desc = "Toggle Wi-Fi";
            cmd = "${noctaliaExe} msg wifi-toggle";
          }
          {
            key = "a";
            desc = "Audio Controls";
            cmd = "${noctaliaExe} msg panel-toggle control-center audio";
          }
          {
            key = "b";
            desc = "Bluetooth Panel";
            cmd = "${noctaliaExe} msg panel-toggle control-center bluetooth";
          }
          {
            key = "t";
            desc = "Toggle Dark/Light";
            cmd = "${noctaliaExe} msg theme-mode-toggle";
          }
          {
            key = "p";
            desc = "Color Picker";
            cmd = "${noctaliaExe} msg color-pick";
          }
          {
            key = "v";
            desc = "Clipboard";
            cmd = "${noctaliaExe} msg panel-toggle clipboard";
          }
          {
            key = "x";
            desc = "Clear Clipboard";
            cmd = "${noctaliaExe} msg clipboard-clear";
          }
          {
            key = "z";
            desc = "Bitwarden";
            cmd = "${noctaliaExe} msg panel-toggle launcher \"/bw\"";
          }
          {
            key = "m";
            desc = "Media Controls";
            cmd = "${noctaliaExe} msg panel-toggle control-center media";
          }
          {
            key = "o";
            desc = "Procmon";
            cmd = "${noctaliaExe} msg panel-toggle weinguyen/procmon:panel";
          }
        ];
      }
      {
        key = "w";
        desc = "Wallpapers";
        submenu = [
          {
            key = "l";
            desc = "Wallpaper Panel";
            cmd = "${skwdWallExe}";
          }
          {
            key = "n";
            desc = "Next Wallpaper";
            cmd = "${skwdWallExe} next";
          }
          {
            key = "p";
            desc = "Previous Wallpaper";
            cmd = "${skwdWallExe} prev";
          }
          {
            key = "r";
            desc = "Random Wallpaper";
            cmd = "${skwdWallExe} random";
          }
        ];
      }
      {
        key = "a";
        desc = "Apps";
        submenu = [
          {
            key = "t";
            desc = "Terminal (footclient)";
            cmd = footclientExe;
          }
          {
            key = "k";
            desc = "Terminal (Kitty)";
            cmd = kittyExe;
          }
          {
            key = "b";
            desc = "Browser (LibreWolf)";
            cmd = librewolfExe;
          }
          {
            key = "m";
            desc = "Messages (AyuGram)";
            cmd = ayugramExe;
          }
          {
            key = "f";
            desc = "Files (Flea)";
            cmd = fleaExe;
          }
          {
            key = "c";
            desc = "Code (VSCodium)";
            cmd = "codium";
          }
          {
            key = "o";
            desc = "Obsidian";
            cmd = obsidianExe;
          }
          {
            key = "d";
            desc = "Office (OnlyOffice)";
            cmd = onlyofficeExe;
          }
          {
            key = "v";
            desc = "Video (VLC)";
            cmd = vlcExe;
          }
          {
            key = "i";
            desc = "Images (nomacs)";
            cmd = nomacsExe;
          }
          {
            key = "p";
            desc = "PDF (Zathura)";
            cmd = zathuraExe;
          }
          {
            key = "l";
            desc = "LocalSend";
            cmd = localsendExe;
          }
          {
            key = "q";
            desc = "qBittorrent";
            cmd = qbittorrentExe;
          }
          {
            key = "r";
            desc = "Sober (Roblox)";
            cmd = "flatpak run org.vinegarhq.Sober";
          }
          {
            key = "s";
            desc = "Spotify";
            cmd = spotifyExe;
          }
        ];
      }
      {
        key = "x";
        desc = "System / TUIs";
        submenu = [
          {
            key = "n";
            desc = "Nick (Nix Console)";
            cmd = "${footclientExe} -e ${nickExe}";
          }
          {
            key = "s";
            desc = "System Monitor (btop)";
            cmd = "${footclientExe} -e ${btopExe}";
          }
          {
            key = "f";
            desc = "Fan Control (aorus-fan)";
            cmd = "${footclientExe} -e ${aorusFanExe}";
          }
          {
            key = "g";
            desc = "GPU Mux (aorus-mux)";
            cmd = "${footclientExe} -e ${aorusMuxExe}";
          }
          {
            key = "m";
            desc = "Music (cliamp)";
            cmd = "${footclientExe} -e ${cliampExe}";
          }
          {
            key = "v";
            desc = "Visualizer (cava)";
            cmd = "${footclientExe} -e ${cavaExe}";
          }
          {
            key = "u";
            desc = "Rebuild (nh os switch)";
            cmd = ''${footclientExe} -e sh -c '${nhExe} os switch; echo; read -n 1 -r -s -p "Press any key..."' '';
          }
          {
            key = "c";
            desc = "Clean Store (nh clean)";
            cmd = ''${footclientExe} -e sh -c '${nhExe} clean all; echo; read -n 1 -r -s -p "Press any key..."' '';
          }
          (mkThemeSwitch {
            key = "l";
            mode = "light";
            label = "Light Mode";
          })
          (mkThemeSwitch {
            key = "d";
            mode = "dark";
            label = "Dark Mode";
          })
        ];
      }
    ];
in
{
  flake.wrappers.wlr-which-key =
    {
      config,
      lib,
      pkgs,
      wlib,
      ...
    }:
    let
      inherit (pkgs.stdenv.hostPlatform) system;
      yamlFormat = pkgs.formats.yaml { };

      kittyExe = lib.getExe' self.packages.${system}.kitty "kitty";
      noctaliaExe = lib.getExe' self.packages.${system}.noctalia "noctalia";
      footExe = lib.getExe' self.packages.${system}.foot "foot";
      footclientExe = lib.getExe' self.packages.${system}.foot "footclient";
      fleaExe = lib.getExe' self.packages.${system}.flea "flea";
      btopExe = lib.getExe' self.packages.${system}.btop "btop";
      cliampExe = lib.getExe' self.packages.${system}.cliamp "cliamp";
      cavaExe = lib.getExe' self.packages.${system}.cava "cava";
      nhExe = lib.getExe' self.packages.${system}.nh "nh";
      nickExe = lib.getExe' self.packages.${system}.nick "nick";
      aorusFanExe = lib.getExe' self.packages.${system}.aorus-fan "aorus-fan";
      aorusMuxExe = lib.getExe' self.packages.${system}.aorus-mux "aorus-mux";

      librewolfExe = lib.getExe' pkgs.librewolf "librewolf";
      ayugramExe = lib.getExe' inputs.ayugram-desktop.packages.${system}.ayugram-desktop "AyuGram";
      skwdWallExe = lib.getExe' inputs.skwd-wall.packages.${system}.skwd-wall-v2 "skwd-wall-v2";
      grimExe = lib.getExe pkgs.grim;
      slurpExe = lib.getExe pkgs.slurp;
      gsrUiCliExe = lib.getExe' pkgs.gpu-screen-recorder-ui "gsr-ui-cli";
      obsidianExe = lib.getExe pkgs.obsidian;
      onlyofficeExe = lib.getExe pkgs.onlyoffice-desktopeditors;
      vlcExe = lib.getExe pkgs.vlc;
      nomacsExe = lib.getExe pkgs.nomacs;
      zathuraExe = lib.getExe pkgs.zathura;
      localsendExe = lib.getExe pkgs.localsend;
      qbittorrentExe = lib.getExe pkgs.qbittorrent;
      spotifyExe = lib.getExe' self.packages.${system}.spotify "spotify";
      sattyExe = lib.getExe' self.packages.${system}.satty "satty";

      # dendrix palette (flake-level), #RRGGBB — wlr-which-key accepts
      # #RRGGBB and #RRGGBBAA; alpha cc = 80% to pair with Umbriel layer blur.
      c = flakeConfig.dendrix.colors;

      mainConfig = yamlFormat.generate "wlr-which-key-config.yaml" config.settings;

      xdgConfigDir = pkgs.linkFarm "wlr-which-key-menus" (
        lib.mapAttrsToList (menuName: menuSettings: {
          name = "wlr-which-key/${menuName}.yaml";
          path = yamlFormat.generate "wlr-which-key-${menuName}.yaml" menuSettings;
        }) config.extraMenus
      );
    in
    {
      imports = [ wlib.modules.default ];

      options = {
        settings = lib.mkOption {
          inherit (yamlFormat) type;
          default = { };
          description = "Main configuration written to wlr-which-key/config.yaml.";
        };

        extraMenus = lib.mkOption {
          type = lib.types.attrsOf yamlFormat.type;
          default = { };
          description = "Additional named menu configs written to wlr-which-key/<name>.yaml.";
        };
      };

      config = {
        package = lib.mkDefault (
          pkgs.writeShellApplication {
            name = "wlr-which-key";
            text = ''
              bin="${lib.getExe pkgs.wlr-which-key}"
              menu_dir="${xdgConfigDir}/wlr-which-key"

              args=()
              has_config=0
              skip_next=0

              for arg in "$@"; do
                if [ "$skip_next" -eq 1 ]; then
                  args+=("$arg")
                  skip_next=0
                  continue
                fi

                case "$arg" in
                  --initial-keys)
                    args+=("$arg")
                    skip_next=1
                    ;;
                  --initial-keys=*)
                    args+=("$arg")
                    ;;
                  -h|--help|-V|--version)
                    exec "$bin" "$@"
                    ;;
                  -*)
                    args+=("$arg")
                    ;;
                  *)
                    if [ "$has_config" -eq 0 ] && [ -f "$menu_dir/$arg.yaml" ]; then
                      args+=("$menu_dir/$arg.yaml")
                      has_config=1
                    elif [ "$has_config" -eq 0 ] && [ -f "$menu_dir/$arg" ]; then
                      args+=("$menu_dir/$arg")
                      has_config=1
                    elif [ "$has_config" -eq 0 ] && [ -f "$arg" ]; then
                      args+=("$arg")
                      has_config=1
                    else
                      args+=("$arg")
                    fi
                    ;;
                esac
              done

              if [ "$has_config" -eq 0 ]; then
                exec "$bin" "${mainConfig}" "''${args[@]}"
              fi

              exec "$bin" "''${args[@]}"
            '';
          }
        );

        settings = {
          font = lib.mkDefault "JetBrainsMono Nerd Font 12";
          background = lib.mkDefault "#${c.base00}cc";
          color = lib.mkDefault "#${c.base05}";
          border = lib.mkDefault "#${c.base0D}";
          separator = lib.mkDefault " ➜ ";
          border_width = lib.mkDefault 1;
          corner_r = lib.mkDefault 0;
          padding = lib.mkDefault 18;
          rows_per_column = lib.mkDefault 8;
          column_padding = lib.mkDefault 28;

          anchor = lib.mkDefault "bottom-right";
          margin_right = lib.mkDefault 8;
          margin_bottom = lib.mkDefault 8;
          margin_left = lib.mkDefault 8;
          margin_top = lib.mkDefault 0;

          inhibit_compositor_keyboard_shortcuts = lib.mkDefault true;
          auto_kbd_layout = lib.mkDefault true;

          menu = lib.mkDefault (mkMenu {
            inherit
              kittyExe
              noctaliaExe
              footExe
              footclientExe
              fleaExe
              btopExe
              cliampExe
              cavaExe
              nhExe
              nickExe
              aorusFanExe
              aorusMuxExe
              librewolfExe
              ayugramExe
              skwdWallExe
              grimExe
              slurpExe
              gsrUiCliExe
              obsidianExe
              onlyofficeExe
              vlcExe
              nomacsExe
              zathuraExe
              localsendExe
              qbittorrentExe
              spotifyExe
              sattyExe
              ;
          });
        };
      };
    };

  flake.modules.homeManager.wlr-which-key =
    {
      osConfig,
      lib,
      pkgs,
      ...
    }:
    let
      inherit (pkgs.stdenv.hostPlatform) system;
      c = osConfig.dendrix.colors;
    in
    {
      imports = [ flakeConfig.flake.wrappers.wlr-which-key.install ];

      config = lib.mkIf (!osConfig.dendrix.isWSL) {
        wrappers.wlr-which-key = {
          enable = true;
          settings = {
            font = "${osConfig.dendrix.fonts.monospace.name} 12";
            background = "#${c.base00}cc";
            color = "#${c.base05}";
            border = "#${c.base0D}";
            menu = mkMenu {
              kittyExe = "kitty";
              noctaliaExe = "noctalia";
              footExe = "foot";
              footclientExe = "footclient";
              fleaExe = "flea";
              btopExe = "btop";
              cliampExe = "cliamp";
              cavaExe = "cava";
              nhExe = "nh";
              nickExe = "nick";
              aorusFanExe = "aorus-fan";
              aorusMuxExe = "aorus-mux";
              spotifyExe = "spotify";

              librewolfExe = lib.getExe' pkgs.librewolf "librewolf";
              ayugramExe = lib.getExe' inputs.ayugram-desktop.packages.${system}.ayugram-desktop "AyuGram";
              skwdWallExe = lib.getExe' inputs.skwd-wall.packages.${system}.skwd-wall-v2 "skwd-wall-v2";
              grimExe = lib.getExe pkgs.grim;
              slurpExe = lib.getExe pkgs.slurp;
              gsrUiCliExe = lib.getExe' pkgs.gpu-screen-recorder-ui "gsr-ui-cli";
              obsidianExe = lib.getExe pkgs.obsidian;
              onlyofficeExe = lib.getExe pkgs.onlyoffice-desktopeditors;
              vlcExe = lib.getExe pkgs.vlc;
              nomacsExe = lib.getExe pkgs.nomacs;
              zathuraExe = lib.getExe pkgs.zathura;
              localsendExe = lib.getExe pkgs.localsend;
              qbittorrentExe = lib.getExe pkgs.qbittorrent;
              sattyExe = "satty";
            };
          };
        };
      };
    };
}
