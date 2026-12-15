{ lib, self, ... }:
{
  flake.wrappers.umbriel =
    { pkgs, ... }:
    let
      inherit (pkgs.stdenv.hostPlatform) system;
      kittyExe = lib.getExe' self.packages.${system}.kitty "kitty";
      noctaliaExe = lib.getExe' self.packages.${system}.noctalia "noctalia";
      wlrWhichKeyExe = lib.getExe' self.packages.${system}.wlr-which-key "wlr-which-key";
    in
    {
      settings.keybinds = {
        # Applications and session
        "Mod+Return" = {
          action = "spawn ${kittyExe}";
          repeat = false;
        };
        "Mod" = "spawn ${noctaliaExe} msg panel-toggle launcher";
        "Mod+Slash" = {
          action = "spawn ${wlrWhichKeyExe}";
          repeat = false;
        };
        "Mod+Shift+P" = {
          action = "spawn ${wlrWhichKeyExe} --initial-keys p";
          repeat = false;
        };
        "Mod+Q" = {
          action = "window-close";
          repeat = false;
        };
        "Mod+Escape" = "session-quit";
        "Mod+Shift+Escape" = {
          action = "shortcuts-inhibit-toggle";
          allow_when_inhibited = true;
          repeat = false;
        };
        "Print" = {
          action = "spawn ${noctaliaExe} msg screenshot-region";
          repeat = false;
        };

        # Media, volume and brightness keys from any input device, routed through the
        # Noctalia shell so its OSDs show. Safe while the session is locked.
        # https://docs.noctalia.dev/noctalia/compositor-settings/umbriel
        XF86AudioRaiseVolume = {
          action = "spawn ${noctaliaExe} msg volume-up";
          allow_when_locked = true;
        };
        XF86AudioLowerVolume = {
          action = "spawn ${noctaliaExe} msg volume-down";
          allow_when_locked = true;
        };
        XF86AudioMute = {
          action = "spawn ${noctaliaExe} msg volume-mute";
          allow_when_locked = true;
          repeat = false;
        };
        XF86AudioPlay = {
          action = "spawn ${noctaliaExe} msg media toggle";
          allow_when_locked = true;
          repeat = false;
        };
        XF86AudioNext = {
          action = "spawn ${noctaliaExe} msg media next";
          allow_when_locked = true;
        };
        XF86AudioPrev = {
          action = "spawn ${noctaliaExe} msg media previous";
          allow_when_locked = true;
        };
        XF86MonBrightnessUp = {
          action = "spawn ${noctaliaExe} msg brightness-up";
          allow_when_locked = true;
        };
        XF86MonBrightnessDown = {
          action = "spawn ${noctaliaExe} msg brightness-down";
          allow_when_locked = true;
        };

        # Focus and movement
        "Mod+Left" = "window-focus-left";
        "Mod+Down" = "window-focus-down";
        "Mod+Up" = "window-focus-up";
        "Mod+Right" = "window-focus-right";
        "Mod+H" = "window-focus-left";
        "Mod+J" = "window-focus-down";
        "Mod+K" = "window-focus-up";
        "Mod+L" = "window-focus-right";
        "Mod+F1" = "window-focus-next";
        "Mod+Shift+Left" = "column-move-left";
        "Mod+Shift+Down" = "window-move-down";
        "Mod+Shift+Up" = "window-move-up";
        "Mod+Shift+Right" = "column-move-right";

        # Window state and layout
        "Mod+T" = {
          action = "window-toggle-floating";
          repeat = false;
        };
        "Mod+Shift+T" = {
          action = "window-focus-switch-floating";
          repeat = false;
        };
        "Mod+P" = {
          action = "window-toggle-pinned";
          repeat = false;
        };
        "Mod+M" = {
          action = "window-toggle-maximize-to-edges";
          repeat = false;
        };
        "Mod+F" = {
          action = "window-toggle-fullscreen";
          repeat = false;
        };
        "Mod+Ctrl+F" = {
          action = "window-toggle-maximize";
          repeat = false;
        };
        "Mod+Alt+F" = {
          action = "window-toggle-windowed-fullscreen";
          repeat = false;
        };
        "Mod+R" = "window-cycle-primary-extent";
        "Mod+Shift+R" = "window-cycle-primary-extent-back";
        "Mod+Minus" = "window-modify-primary-extent -0.02";
        "Mod+Equal" = "window-modify-primary-extent +0.02";
        "Mod+Ctrl+Minus" = "window-modify-secondary-extent -0.02";
        "Mod+Ctrl+Equal" = "window-modify-secondary-extent +0.02";
        "Mod+Comma" = "window-consume-left";
        "Mod+Period" = "window-consume-right";
        "Mod+Ctrl+Comma" = "window-consume-from-left";
        "Mod+Ctrl+Period" = "window-consume-from-right";
        # Needs layout.mode = "dwindle".
        # "Mod+Alt+T" = "layout-toggle-split";
        "Mod+W" = {
          action = "column-toggle-tabbed";
          repeat = false;
        };
        "Mod+Alt+Right" = "column-focus-tab-next";
        "Mod+Alt+Left" = "column-focus-tab-previous";
        "Mod+WheelUp" = "window-focus-left";
        "Mod+WheelDown" = "window-focus-right";
        # Magnify the output under the pointer, following it.
        "Mod+Ctrl+WheelUp" = "zoom-in";
        "Mod+Ctrl+WheelDown" = "zoom-out";
        "Mod+O" = {
          action = "overview-toggle";
          repeat = false;
        };
        # Optional live window overview, independent of the workspace overview.
        "Mod+Shift+O" = {
          action = "overview-toggle spread";
          repeat = false;
        };

        # Workspaces
        # Default binds use positional `--index` slots on the current output (for dynamic workspaces).
        # For global named workspaces (e.g. `workspaces = ["1", "2"]` or `[[workspace]]`), drop `--index`:
        #   "Mod+1" = "workspace-switch 1"            # jump to named workspace "1" on whichever output holds it
        #   "Mod+1" = "workspace-switch 1"            # jump to named workspace "1" on whichever output holds it
        #   "Mod+1" = "workspace-switch 1 --create";  # or create "1" on demand if not declared
        #   "Mod+Ctrl+1" = "workspace-switch 1 --pull" # move "1" onto this output, wherever it is
        # Move the whole workspace, retaining its name, layout, and windows.
        # "Mod+Ctrl+Page_Down" = "workspace-move-to-output-next";
        # "Mod+Ctrl+Page_Up" = "workspace-move-to-output-previous";
        # "Mod+Ctrl+W" = "workspace-move-to-output current WEB";
        # Return a moved workspace (or all moved workspaces) to its home output.
        # "Mod+Ctrl+H" = "workspace-return-home";
        # "Mod+Ctrl+Shift+H" = "workspace-return-home --all";
        # Swap the active workspace's windows with position 3, keeping their layout. Names stay in place.
        # "Mod+Ctrl+3" = "workspace-swap --index 3";
        "Mod+1" = "workspace-switch --index 1";
        "Mod+2" = "workspace-switch --index 2";
        "Mod+3" = "workspace-switch --index 3";
        "Mod+4" = "workspace-switch --index 4";
        "Mod+5" = "workspace-switch --index 5";
        "Mod+6" = "workspace-switch --index 6";
        "Mod+7" = "workspace-switch --index 7";
        "Mod+8" = "workspace-switch --index 8";
        "Mod+9" = "workspace-switch --index 9";
        "Mod+Shift+1" = "window-move-to-workspace --index 1";
        "Mod+Shift+2" = "window-move-to-workspace --index 2";
        "Mod+Shift+3" = "window-move-to-workspace --index 3";
        "Mod+Shift+4" = "window-move-to-workspace --index 4";
        "Mod+Shift+5" = "window-move-to-workspace --index 5";
        "Mod+Shift+6" = "window-move-to-workspace --index 6";
        "Mod+Shift+7" = "window-move-to-workspace --index 7";
        "Mod+Shift+8" = "window-move-to-workspace --index 8";
        "Mod+Shift+9" = "window-move-to-workspace --index 9";
        # Scratchpad
        "Mod+Shift+Space" = {
          action = "window-move-to-scratchpad";
          repeat = false;
        };
        "Mod+Space" = "scratchpad-toggle";
        "Mod+Ctrl+Space" = {
          action = "window-restore-from-scratchpad";
          repeat = false;
        };
        "Mod+Tab" = "scratchpad-focus-next";
      };
    };
}
