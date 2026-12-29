{ lib, self, ... }:
{
  flake.wrappers.umbriel =
    { pkgs, ... }:
    let
      inherit (pkgs.stdenv.hostPlatform) system;
      footclientExe = lib.getExe' self.packages.${system}.foot "footclient";
      noctaliaExe = lib.getExe' self.packages.${system}.noctalia "noctalia";
      wlrWhichKeyExe = lib.getExe' self.packages.${system}.wlr-which-key "wlr-which-key";
      gsrUiCliExe = lib.getExe' pkgs.gpu-screen-recorder-ui "gsr-ui-cli";
      fleaExe = lib.getExe' self.packages.${system}.flea "flea";
    in
    {
      settings = {
        keybinds = {
          # Applications, session, and quick menus
          "Mod+Return" = {
            action = "spawn ${footclientExe}";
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
          "Mod+N" = "spawn ${wlrWhichKeyExe} --initial-keys n";
          "Mod+A" = "spawn ${wlrWhichKeyExe} --initial-keys a";
          "Mod+Shift+W" = {
            action = "spawn ${wlrWhichKeyExe} --initial-keys w";
            repeat = false;
          };
          "Mod+Shift+C" = {
            action = "spawn ${wlrWhichKeyExe} --initial-keys s";
            repeat = false;
          };
          "Mod+X" = {
            action = "spawn ${wlrWhichKeyExe} --initial-keys x";
            repeat = false;
          };
          "Mod+Q" = {
            action = "window-close";
            repeat = false;
          };
          "Mod+Alt+Escape" = "session-quit";
          "Mod+Shift+Escape" = {
            action = "shortcuts-inhibit-toggle";
            allow_when_inhibited = true;
            repeat = false;
          };
          "Alt+Z" = {
            action = "spawn ${gsrUiCliExe} toggle-show";
            repeat = false;
          };
          "Mod+Shift+S" = {
            action = "spawn ${noctaliaExe} msg screenshot-region";
            repeat = false;
          };
          "Print" = {
            action = "spawn ${noctaliaExe} msg screenshot-region";
            repeat = false;
          };
          "Shift+Print" = {
            action = "spawn ${noctaliaExe} msg screenshot-window";
            repeat = false;
          };
          "Alt+Print" = {
            action = "screenshot-output";
            repeat = false;
          };

          # Panels and system controls (Omarchy "Mod+Ctrl+<key>" plane)
          "Mod+Ctrl+L" = {
            action = "spawn ${noctaliaExe} msg session lock";
            repeat = false;
          };
          "Mod+Ctrl+A" = {
            action = "spawn ${noctaliaExe} msg panel-toggle control-center audio";
            repeat = false;
          };
          "Mod+Ctrl+B" = {
            action = "spawn ${noctaliaExe} msg panel-toggle control-center bluetooth";
            repeat = false;
          };
          "Mod+Ctrl+N" = {
            action = "spawn ${noctaliaExe} msg panel-toggle control-center network";
            repeat = false;
          };
          "Mod+Ctrl+P" = {
            action = "spawn ${noctaliaExe} msg panel-toggle session";
            repeat = false;
          };

          # Media, volume, and brightness keys (Noctalia OSDs, safe on lock screen)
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
          "Mod+Shift+H" = "column-move-left";
          "Mod+Shift+J" = "window-move-down";
          "Mod+Shift+K" = "window-move-up";
          "Mod+Shift+L" = "column-move-right";

          # Layout mode switching (dwindle default + runtime toggle / direct switch)
          "Mod+Alt+T" = {
            action = "workspace-set-layout toggle";
            repeat = false;
          };
          "Mod+Ctrl+D" = {
            action = "workspace-set-layout dwindle";
            repeat = false;
          };
          "Mod+Ctrl+S" = {
            action = "workspace-set-layout scrolling";
            repeat = false;
          };
          "Mod+Alt+Slash" = {
            action = "layout-toggle-split";
            repeat = false;
          };

          # Window state, sizing, and layout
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
          "Mod+Minus" = "window-modify-primary-extent -0.01";
          "Mod+Equal" = "window-modify-primary-extent +0.01";
          "Mod+Alt+Minus" = "window-modify-primary-extent -0.05";
          "Mod+Alt+Equal" = "window-modify-primary-extent +0.05";

          # Scrolling layout strip, centering, and column consume binds
          "Mod+BracketLeft" = "layout-scroll-left";
          "Mod+BracketRight" = "layout-scroll-right";
          "Mod+C" = {
            action = "column-center";
            repeat = false;
          };
          "Mod+Comma" = "window-consume-left";
          "Mod+Period" = "window-consume-right";
          "Mod+Ctrl+Comma" = "window-consume-from-left";
          "Mod+Ctrl+Period" = "window-consume-from-right";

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
          # Expel/toggle window in/out of adjacent columns
          "Mod+Shift+Comma" = "window-consume-or-expel-left";
          "Mod+Shift+Period" = "window-consume-or-expel-right";

          # Jump column to start/end of strip & mouse-drag panning
          "Mod+Home" = "column-move-to-first";
          "Mod+End" = "column-move-to-last";
          "Mod+MouseLeft" = "layout-scroll-drag";

          # Vertical / secondary extent in multi-window columns
          # Vertical / secondary extent in multi-window columns (fraction required)
          "Mod+Shift+Equal" = "window-modify-secondary-extent +0.02";
          "Mod+Shift+Minus" = "window-modify-secondary-extent -0.02";
          "Mod+Alt+R" = "window-cycle-secondary-extent";

          # Tab reordering & bar toggle
          "Mod+Ctrl+Left" = "column-move-tab-previous";
          "Mod+Ctrl+Right" = "column-move-tab-next";
          "Mod+Alt+W" = {
            action = "column-toggle-tab-bar";
            repeat = false;
          };

          # Move entire column across outputs or workspaces
          "Mod+Ctrl+Shift+Left" = "column-move-to-output-left";
          "Mod+Ctrl+Shift+Right" = "column-move-to-output-right";
          "Mod+Ctrl+Up" = "column-move-to-workspace-previous";
          "Mod+Ctrl+Down" = "column-move-to-workspace-next";
          "Mod+V" = {
            action = "spawn ${noctaliaExe} msg panel-toggle clipboard";
            repeat = false;
          };

          # Session / power chooser (replace with your menu/script if you want a GUI prompt)
          "Mod+Escape" = {
            action = "spawn ${noctaliaExe} msg panel-toggle session";
            repeat = false;
          };
          "Mod+E" = {
            action = "spawn ${fleaExe}";
            repeat = false;
          };
          "Alt+F4" = {
            action = "window-close";
            repeat = false;
          };
          "Alt+Tab" = "spawn ${noctaliaExe} msg window-switcher hold";
          "Alt+Shift+Tab" = "spawn ${noctaliaExe} msg window-switcher hold reverse";
        };
      };
    };
}
