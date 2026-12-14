{ inputs, ... }:
{
  flake.modules.nixos.umbriel =
    {
      config,
      lib,
      ...
    }:
    {
      imports = [
        inputs.umbriel.nixosModules.default
      ];

      config = lib.mkIf (!config.dendrix.isWSL) {
        programs.umbriel = {
          enable = true;
        };
      };
    };

  flake.modules.homeManager.umbriel =
    {
      config,
      osConfig,
      lib,
      ...
    }:
    let
      cfg = config.dendrix.umbriel;
      hasHiDPI = lib.any (out: (out.scale or 1) > 1) (lib.attrValues cfg.outputs);
    in
    {
      imports = [
        inputs.umbriel.homeModules.default
      ];

      options.dendrix.umbriel.outputs = lib.mkOption {
        type = lib.types.attrsOf (lib.types.attrsOf lib.types.anything);
        default = { };
        description = "Per-host monitor output configurations for Umbriel.";
      };

      config = lib.mkIf (!osConfig.dendrix.isWSL) {
        programs.umbriel = {
          enable = true;
          # https://docs.noctalia.dev/umbriel
          settings = {
            include.optional.files = [
              # TODO: Swap with stylix in the future
              "~/.config/umbriel/noctalia.toml"
            ];
            # https://docs.noctalia.dev/umbriel/general
            general = {
              autostart = [ "noctalia" ];
              xwayland = true;
              # True on 1080p (scale <= 1), automatically false if any monitor scales > 1
              xwayland_native_resolution = lib.mkDefault (!hasHiDPI);
              xwayland_xsettings = true;
              xwayland_primary_output = lib.mkDefault "eDP-1";
              nvidia_sync_workaround = true;
              attach_model_dialogs = true;
            };
            output = cfg.outputs;
            # https://docs.noctalia.dev/umbriel/appearance
            appearance = {
              border_width = 2;
              corner_radius = 0;
              prefer_no_csd = true;
              drag_opacity = 0.75;
              opaque_fullscreen = true;
              blur = {
                enabled = true;
                client_requests = true;
                optimized = true;
                passes = 2;
                radius = 5;
                # TODO: Try different noise values
                noise = 0.4;
                brightness = 0.9;
                saturation = 1.1;
              };
              shadow = {
                enabled = true;
                softness = 10;
                offset_x = 2;
                offset_y = 2;
              };
              input.keyboard.numlock_toggle = true;
              # https://docs.noctalia.dev/umbriel/layout/
              layout = {
                mode = "scrolling"; # "scrolling", "dwindle", "master", or "stacking".
                extent_presets = [
                  0.333
                  0.5
                  0.667
                ];

                # What a tiled or stacking window's own maximize button does: "column" uses
                # normal layout maximize; "edges" fills the usable area without struts, gaps,
                # or borders. The window-toggle-maximize action is unaffected.
                # client_maximize = "column"
              };

              # TODO: Separate configurations across
              # Note: [[x]] = { x = [{ x = y; }]; }
              window_rule = [
                {
                  blur = true;
                }
                {
                  match = {
                    app_id = "^dev.noctalia.Noctalia$";
                  };
                  default_floating = true;
                  default_floating_size_px = {
                    width = 1020;
                    height = 900;
                  };
                }
                {
                  match = {
                    app_id = "^dev.noctalia.UmbrielSharePicker$";
                  };
                  default_floating = true;
                  default_floating_size_px = {
                    width = 800;
                    height = 600;
                  };
                }
                {
                  match = {
                    app_id = "^dev.noctalia.UmbrielShortcuts$";
                  };
                  default_floating = true;
                  default_floating_size_px = {
                    width = 940;
                    height = 640;
                  };
                }
                {
                  match = {
                    title = "^(Picture-in-Picture|Picture in picture)$";
                  };
                  default_floating = true;
                  default_maximize = false;
                  default_position = {
                    x = 20;
                    y = 20;
                    anchor = "bottom_right";
                  };
                  # Uncomment both to keep focus on your current window when Picture-in-Picture opens or requests activation.
                  # default_focused = false;
                  # focus_on_activate = false;
                }
                {
                  match = {
                    title = "^notificationtoasts_.+_desktop";
                  };
                  default_position = {
                    x = 0;
                    y = 0;
                    anchor = "bottom_right";
                  };
                  default_focused = false;
                  default_pinned = true;
                }
              ];
              layer_rule = [
                {
                  match = {
                    namespace = "^noctalia-(bar-[^\"]+|notification|dock|panel|attached-panel|osd|desktop-widget-[^\"]*)$";
                  };
                  blur = true;
                  blur_ignore_alpha = 0.4;
                  blur_popups = true;
                }
                {
                  match = {
                    namespace = "^noctalia-(notification|dock|panel|attached-panel|osd)$";
                  };
                  blur_optimized = false;
                }
              ];
              hot_corners = {
                top_left = {
                  enabled = true;
                  delay_ms = 500;
                  action = "overview-open";
                };
              };
            };
          };
        };
      };
    };
}
