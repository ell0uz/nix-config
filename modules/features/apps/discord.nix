{ inputs, ... }:
{
  flake.modules.nixos.discord =
    { config, lib, ... }:
    lib.mkIf (!config.dendrix.isWSL) {
      nixpkgs.config.allowUnfreePackages = [ "discord" ];
    };

  flake.modules.homeManager.discord =
    {
      osConfig,
      lib,
      pkgs,
      ...
    }:
    let
      c = osConfig.dendrix.colors;
      base24 = inputs.self.lib.base24 or null;

      hexLum =
        hex:
        let
          h = lib.toUpper (lib.removePrefix "#" hex);
          r = (lib.fromHexString (lib.substring 0 2 h)) / 255.0;
          g = (lib.fromHexString (lib.substring 2 2 h)) / 255.0;
          b = (lib.fromHexString (lib.substring 4 2 h)) / 255.0;
        in
        0.299 * r + 0.587 * g + 0.114 * b;

      pickInk =
        bgHex: darkHex: lightHex:
        if (base24 != null) then
          "#${
            base24.bestInk bgHex [
              darkHex
              lightHex
            ]
          }"
        else if hexLum bgHex < 0.55 then
          "#${lightHex}"
        else
          "#${darkHex}";

      normHex = hex: "#${lib.toLower (lib.removePrefix "#" hex)}";

      crust = normHex (c.base10 or c.base00);
      mantle = normHex c.base00;
      base = normHex c.base01;
      surface0 = normHex c.base02;
      surface1 = normHex c.base03;
      surface2 = normHex c.base04;
      overlay0 = normHex c.base04;
      overlay2 = normHex c.base05;
      subtext0 = normHex c.base05;
      subtext1 = normHex c.base06;
      text = normHex c.base07;
      peach = normHex c.base09;
      yellow = normHex c.base0A;
      green = normHex c.base0B;
      sky = normHex c.base0C;
      sapphire = normHex c.base0C;
      blue = normHex c.base0D;
      mauve = normHex c.base0E;
      pink = normHex (c.base0F or c.base0E);
      red = normHex c.base08;

      brand = blue;
      brandInk = pickInk brand c.base00 c.base07;
      statusInk = bg: pickInk bg c.base00 c.base07;

      themeFileName = "dendrix.theme.css";
      themeFile = pkgs.writeText themeFileName ''
        /* @name Dendrix
           @author ell0uz */

        :root {
          /* Phoenix native surface ramp */
          --bg-tertiary: ${crust};
          --bg-secondary: ${mantle};
          --bg-primary: ${base};
          --bg-elevated: ${surface0};
          --accent-color: ${brand};
          --ui-border-color: ${surface1};
          --text-normal: ${text};
          --text-muted: ${subtext0};
          --radius-scale: 1.0;

          /* Base palette & brand tokens */
          --brand-100: ${brand};
          --brand-130: ${brand};
          --brand-160: ${brand};
          --brand-200: ${brand};
          --brand-230: ${brand};
          --brand-260: ${brand};
          --brand-300: ${brand};
          --brand-330: ${brand};
          --brand-360: ${brand};
          --brand-400: ${brand};
          --brand-430: ${brand};
          --brand-460: ${brand};
          --brand-500: ${brand} !important;
          --brand-530: ${sapphire};
          --brand-560: ${blue};
          --brand-600: ${blue};
          --brand-630: ${blue};
          --brand-660: ${blue};
          --brand-700: ${blue};
          --brand-730: ${blue};
          --brand-760: ${blue};
          --brand-800: ${crust};
          --brand-830: ${crust};
          --brand-860: ${crust};
          --brand-900: ${crust};
          --brand-05a: ${brand};
          --brand-10a: ${brand};
          --brand-15a: ${brand};
          --brand-20a: ${brand};
          --brand-25a: ${brand};
          --brand-30a: ${brand};
          --brand-35a: ${brand};
          --brand-40a: ${brand};
          --brand-45a: ${brand};
          --brand-50a: ${brand};
          --brand-55a: ${brand};
          --brand-60a: ${brand};
          --brand-65a: ${brand};
          --brand-70a: ${brand};
          --brand-75a: ${brand};
          --brand-80a: ${brand};
          --brand-85a: ${brand};
          --brand-90a: ${brand};
          --brand-95a: ${brand};

          --__header-bar-background: ${mantle} !important;

          --text-default: ${text};
          --text-link: ${blue} !important;
          --text-brand: ${brand};
          --text-strong: ${text} !important;
          --text-subtle: ${subtext1};

          --text-feedback-positive: ${green};
          --text-feedback-critical: ${red};
          --text-feedback-warning: ${yellow};
          --text-feedback-info: ${blue};

          --message-reacted-background-default: ${surface0} !important;
          --message-reacted-text-default: ${brand};

          --opacity-blurple-8: ${surface0};
          --opacity-blurple-16: ${surface0};
          --opacity-blurple-24: ${surface1};
          --opacity-blurple-32: ${surface1};
          --opacity-blurple-60: ${brand};
          --blurple-50: ${brand};
          --blurple-60: ${blue};

          --app-frame-background: ${crust};

          --background-secondary-alt: ${mantle} !important;
          --background-accent: ${surface1} !important;
          --background-surface-highest: ${surface0} !important;
          --background-surface-higher: ${surface0} !important;
          --background-surface-high: ${base} !important;

          --background-base-lowest: ${crust} !important;
          --background-base-lower: ${mantle} !important;
          --background-base-low: ${base} !important;
          --bg-surface-raised: ${mantle};
          --background-gradient-highest: ${base};
          --home-background: ${base};

          --chat-background: ${base};
          --chat-background-default: ${base};
          --chat-border: ${crust};
          --chat-text-muted: ${subtext0};

          --checkbox-icon-active: ${brandInk};
          --checkbox-border-default: ${overlay0};

          --radio-thumb-background-active: ${brandInk};

          --border-muted: ${surface0};
          --border-strong: ${mantle};
          --border-normal: ${crust};
          --border-subtle: ${base} !important;
          --background-mod-muted: ${mantle};
          --background-mod-normal: ${surface0};
          --background-mod-subtle: ${surface0} !important;
          --background-mod-strong: ${surface1} !important;
          --custom-channel-members-bg: ${mantle};
          --custom-status-bubble-background: ${crust} !important;
          --custom-status-bubble-background-color: ${mantle} !important;
          --card-background-default: ${surface0} !important;

          --background-feedback-positive: ${surface0};
          --icon-feedback-positive: ${green};
          --background-feedback-warning: ${surface0};
          --icon-feedback-warning: ${yellow};
          --background-feedback-critical: ${surface0};
          --icon-feedback-critical: ${red};
          --background-feedback-info: ${surface0};
          --icon-feedback-info: ${sky};
          --background-feedback-notification: ${red};
          --icon-feedback-notification: ${red};
          --badge-notification-background: ${red};

          --status-positive: ${green};
          --status-positive-background: ${green};
          --status-positive-text: ${statusInk green};
          --status-warning: ${yellow};
          --status-warning-background: ${yellow};
          --status-warning-text: ${statusInk yellow};
          --status-danger: ${red};

          --black-500: ${text} !important;
          --white: ${brandInk} !important;
          --white-500: ${brandInk} !important;

          --green-360: ${green};
          --green-300: ${green};
          --yellow-360: ${yellow};
          --yellow-300: ${yellow};
          --red-400: ${red};
          --red-430: ${red};
          --red-500: ${red};
          --blue-500: ${blue};
          --blue-530: ${blue};

          --primary-100: ${subtext1};
          --primary-200: ${subtext0};
          --primary-300: ${subtext1};
          --primary-400: ${subtext1};
          --primary-630: ${surface0};
          --primary-700: ${surface1};
          --primary-800: ${crust};

          --guild-boosting-pink: ${pink};
          --guild-boosting-blue: ${blue};
          --guild-boosting-purple: ${mauve};
          --premium-perk-yellow: ${yellow};
          --premium-perk-purple: ${mauve};
          --premium-perk-dark-blue: ${blue};
          --premium-perk-light-blue: ${sky};
          --premium-perk-blue: ${blue};
          --premium-perk-green: ${green};
          --premium-perk-pink: ${pink};
          --premium-perk-orange: ${peach};

          --premium-tier-0-blue: ${blue};
          --premium-tier-0-purple: ${mauve};
          --premium-tier-1-blue-for-gradients: ${sapphire};
          --premium-tier-1-dark-blue-for-gradients: ${blue};
          --premium-tier-2-purple-for-gradients: ${mauve};
          --premium-tier-2-purple-for-gradients-2: ${mauve};
          --premium-tier-2-pink-for-gradients: ${pink};

          --control-primary-background-default: ${brand};
          --control-primary-background-hover: ${sapphire};
          --control-primary-background-active: ${blue};

          --control-secondary-background-default: ${surface1} !important;
          --control-secondary-background-hover: ${surface2};
          --control-secondary-background-active: ${surface2};
          --control-secondary-border-default: ${surface0};
          --control-secondary-text-default: ${text} !important;
          --control-secondary-text-hover: ${text};

          --control-critical-primary-background-default: ${red};
          --control-critical-primary-background-hover: ${red};
          --control-critical-primary-background-active: ${red};
          --control-critical-primary-text-default: ${statusInk red};
          --control-critical-primary-text-hover: ${statusInk red};

          --control-critical-secondary-background-default: transparent;
          --control-critical-secondary-background-hover: ${surface0};
          --control-critical-secondary-background-active: ${surface1};
          --control-critical-secondary-border-default: ${red};
          --control-critical-secondary-border-hover: ${red};
          --control-critical-secondary-border-active: ${red};
          --control-critical-secondary-text-default: ${text};
          --control-critical-secondary-text-hover: ${statusInk red};
          --control-critical-secondary-text-active: ${statusInk red};

          --control-connected-background-default: ${green};
          --control-connected-background-hover: ${green};
          --control-connected-background-active: ${green};
          --control-connected-border-default: ${green};
          --control-connected-border-hover: ${green};
          --control-connected-border-active: ${green};

          --button-outline-primary-text: ${text};
          --button-outline-brand-text: ${text};
          --button-outline-brand-background-hover: ${brand};
          --button-outline-brand-border-active: ${brand};

          --modal-background: ${base} !important;
          --modal-footer-background: ${base};

          --scrollbar-thin-thumb: ${brand};
          --scrollbar-thin-track: transparent;
          --scrollbar-auto-thumb: ${brand};
          --scrollbar-auto-track: ${crust};
          --scrollbar-auto-scrollbar-color-thumb: ${brand};
          --scrollbar-auto-scrollbar-color-track: ${crust};

          --input-background-default: ${crust};
          --input-text-default: ${text};
          --input-placeholder-text-default: ${subtext1};
          --input-border-default: ${overlay0};

          --logo-primary: ${text};

          --control-brand-foreground: ${brand};
          --control-brand-foreground-new: ${brand};
          --mention-foreground: ${brand};
          --mention-background: ${surface0};

          --message-mentioned-background-default: ${surface0};
          --message-mentioned-background-hover: ${surface0};
          --message-background-hover: ${mantle} !important;
          --message-automod-background-default: ${surface0};
          --message-automod-background-hover: ${surface0};
          --message-highlight-background-default: ${surface0};
          --message-highlight-background-hover: ${surface0};

          --background-code: ${base};

          --channels-default: ${subtext0} !important;
          --channel-icon: ${subtext0} !important;
          --channel-text-area-placeholder: ${subtext1};
          --channeltextarea-background: ${mantle};

          --icon-muted: ${subtext0} !important;
          --icon-voice-muted: ${red};
          --icon-default: ${text};
          --icon-strong: ${text};
          --icon-subtle: ${subtext1};

          --textbox-markdown-syntax: ${overlay0};

          --spoiler-revealed-background: ${surface0};
          --spoiler-hidden-background: ${surface2};

          --__adaptive-focus-ring-color: ${brand};

          --interactive-icon-default: ${text} !important;
          --interactive-icon-hover: ${text};
          --interactive-icon-active: ${text};
          --interactive-text-default: ${text} !important;
          --interactive-text-hover: ${text};
          --interactive-text-active: ${text};
          --interactive-muted: ${overlay0};

          --interactive-background-hover: ${overlay2};
          --interactive-background-selected: ${overlay0};
          --interactive-background-active: ${text};

          --__spoiler-background-color--hidden: ${surface2};
          --__spoiler-warning-background-color: ${surface1};

          --user-profile-overlay-background: ${mantle};
          --user-profile-overlay-background-hover: ${surface0};

          --plum-23: ${base};
          --badge-text-brand: ${brandInk};

          --text-status-online: ${green};
          --text-status-idle: ${yellow};
          --text-status-dnd: ${red};
          --text-status-offline: ${subtext1};

          --icon-status-online: ${green};
          --icon-status-idle: ${yellow};
          --icon-status-dnd: ${red};
          --icon-status-offline: ${subtext1};

          --twitch: ${mauve};
          --playstation: ${blue};
          --spotify: ${green};

          --notice-background-critical: ${red};
          --notice-background-info: ${blue};
          --notice-background-positive: ${green};
          --notice-background-warning: ${yellow};
          --notice-text-critical: ${statusInk red};
          --notice-text-info: ${statusInk blue};
          --notice-text-positive: ${statusInk green};
          --notice-text-warning: ${statusInk yellow};
        }
      '';
    in
    {
      imports = [
        inputs.nixcord.homeModules.nixcord
      ];

      config = lib.mkIf (!osConfig.dendrix.isWSL) {
        home.persistence."/persist" = lib.mkIf osConfig.dendrix.hasImpermanence {
          directories = [
            ".local/share/discord-phoenix"
          ];
        };

        programs.nixcord = {
          enable = true;
          discord.electron.enable = false;
          discord.phoenix = {
            enable = true;
            clientMod = "sunbird";
            sunbird.themes.dendrix = {
              file = themeFile;
            };
          };

          config.plugins.sunbird = {
            call-timer.enable = true;
            anonymise-file-names.enable = true;
            bigger-stream-preview.enable = true;
            blur-nsfw.enable = true;
            clear-urls.enable = true;
            dearrow.enable = true;
            desktop-themes = {
              enable = true;
              theme = "file:${themeFileName}";
            };
            disable-call-idle.enable = true;
            fakenitro.enable = true;
            favorite-anything.enable = true;
            fix-embeds.enable = true;
            font-changer.enable = true;
            global-badges.enable = true;
            hide-composer-buttons.enable = true;
            gif-provider-switcher.enable = true;
            member-count.enable = true;
            message-latency.enable = true;
            message-logger.enable = true;
            native-titlebar.enable = true;
            no-ads.enable = true;
            no-f1.enable = true;
            no-telemetry.enable = true;
            quick-delete.enable = true;
            platform-indicators.enable = true;
            permissions-viewer.enable = true;
            relationship-notifier.enable = true;
            scroll-speed-fix.enable = true;
            show-me-your-name.enable = true;
            show-timeout-duration.enable = true;
            spotify-tweaks.enable = true;
            view-icons.enable = true;
            valid-user.enable = true;
            translate.enable = true;
            stream-codec-selector.enable = true;
            voice-indicator.enable = true;
            more-quick-reactions.enable = true;
          };
        };
      };
    };
}
