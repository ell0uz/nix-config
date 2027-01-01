{
  inputs,
  config,
  ...
}:
let
  flakeConfig = config;

  mkMenu =
    {
      kittyExe ? "kitty",
      noctaliaExe ? "noctalia",
      footExe ? "foot",
      footclientExe ? "footclient",
      fleaExe ? "flea",
      btopExe ? "btop",
      cliampExe ? "cliamp",
      cavaExe ? "cava",
      nhExe ? "nh",
      nickExe ? "nick",
      aorusFanExe ? "aorus-fan",
      aorusMuxExe ? "aorus-mux",
      librewolfExe ? "librewolf",
      ayugramExe ? "AyuGram",
      skwdWallExe ? "skwd-wall-v2",
      grimExe ? "grim",
      slurpExe ? "slurp",
      gsrUiCliExe ? "gsr-ui-cli",
      obsidianExe ? "obsidian",
      onlyofficeExe ? "onlyoffice-desktopeditors",
      vlcExe ? "vlc",
      nomacsExe ? "nomacs",
      zathuraExe ? "zathura",
      localsendExe ? "localsend",
      qbittorrentExe ? "qbittorrent",
      spotifyExe ? "spotify",
      sattyExe ? "satty",
      opencodeExe ? "opencode",
    }:
    let
      mkThemeSwitch =
        {
          key,
          mode,
          label,
        }:
        let
          # Map mode to freedesktop color-scheme preference
          colorScheme = if mode == "light" then "prefer-light" else "prefer-dark";
        in
        {
          inherit key;
          desc = "Switch to ${label}";
          cmd = ''
            ${footExe} --fullscreen -e bash -c '
              printf "\n\tSwitching to ${label}...\n\n"

              switch_ok=0
              if [ "${mode}" = "default" ]; then
                sudo /nix/var/nix/profiles/system/bin/switch-to-configuration switch && switch_ok=1
              elif [ -x "/nix/var/nix/profiles/system/specialisation/${mode}/bin/switch-to-configuration" ]; then
                sudo "/nix/var/nix/profiles/system/specialisation/${mode}/bin/switch-to-configuration" switch && switch_ok=1
              elif command -v ${nhExe} >/dev/null 2>&1; then
                ${nhExe} os switch --ask -s ${mode} && switch_ok=1
              else
                nixos-rebuild switch --sudo --specialisation ${mode} && switch_ok=1
              fi

              if [ "$switch_ok" -eq 1 ]; then
                printf "\n\tReloading user session & themes...\n"

                # 1. Ensure Home Manager user activation has finished
                systemctl --user start "home-manager-$USER.service" 2>/dev/null || true

                # 2. Force GTK4 / libadwaita / xdg-desktop-portal color-scheme update
                if command -v gsettings >/dev/null 2>&1; then
                  gsettings set org.gnome.desktop.interface color-scheme "${colorScheme}" 2>/dev/null || true
                fi

                # 3. Reload Kitty instances in-place (no window close needed)
                pkill -SIGUSR1 -x kitty 2>/dev/null || true

                # 4. Restart Noctalia (systemd unit if present, else manual respawn)
                if systemctl --user is-active --quiet noctalia.service 2>/dev/null; then
                  systemctl --user restart noctalia.service
                else
                  pkill -x noctalia || pkill -x .noctalia-wrap || true
                  sleep 0.5
                  setsid -f ${noctaliaExe} >/dev/null 2>&1 </dev/null
                fi

                # 5. Restart XDG portals if GTK/Qt apps ignore the scheme flip
                systemctl --user restart xdg-desktop-portal-gtk.service 2>/dev/null || true

                # 6. Prompt for destructive restarts (foot server)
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
            key = "q";
            desc = "Quadra (Roblox)";
            cmd = "flatpak run org.quadrahq.Quadra";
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
          {
            key = "q";
            desc = "Quadra TUI (Roblox)";
            cmd = "${footclientExe} -e sh -c 'flatpak run org.quadrahq.Quadra --tui'";
          }
          {
            key = "o";
            desc = "OpenCode";
            cmd = "${footclientExe} -o pad=0x0 -e sh -c '${opencodeExe}'";
          }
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
      yamlFormat = pkgs.formats.yaml { };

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
          corner_r = lib.mkDefault 8;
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

          menu = lib.mkDefault (mkMenu { });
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
            corner_r = osConfig.dendrix.radius.overlay;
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
              opencodeExe = "opencode";
            };
          };
        };
      };
    };
}
