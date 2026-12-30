{ inputs, ... }:
{
  flake.modules.homeManager.librewolf =
    {
      osConfig,
      lib,
      pkgs,
      ...
    }:
    let
      c = osConfig.dendrix.colors;
      polarity = osConfig.dendrix.base24Meta.polarity or "dark";
      chromeScheme = if polarity == "light" then "light" else "dark";
      base24 = inputs.self.lib.base24 or null;

      # Fallback contrast helper if dendrix.base24 isn't exposed on inputs.self.lib.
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

      # Dendrix base24 surface/text/accent tokens for userChrome.
      crust = normHex (c.base10 or c.base00);
      mantle = normHex c.base00;
      base = normHex c.base01;
      surface0 = normHex c.base02;
      surface1 = normHex c.base03;
      text = normHex c.base05;
      subtext0 = normHex (c.base04 or c.base05);
      accent = normHex c.base0D;
      accentHover = normHex (c.base0C or c.base0D);
      accentInk = pickInk accent c.base00 c.base07;

      betterfoxSettings = lib.mapAttrs (_: lib.mkDefault) {
        # Betterfox baseline preferences (all wrapped with lib.mkDefault)
        "gfx.content.skia-font-cache-size" = 20;
        "content.notify.interval" = 100000;
        "gfx.canvas.accelerated.cache-size" = 512;
        "media.cache_readahead_limit" = 3600;
        "media.cache_resume_threshold" = 1800;
        "image.mem.decode_bytes_at_a_time" = 32768;
        "network.buffer.cache.size" = 65535;
        "network.buffer.cache.count" = 48;
        "network.http.max-connections" = 1800;
        "network.http.max-persistent-connections-per-server" = 10;
        "network.http.max-urgent-start-excessive-connections-per-host" = 5;
        "network.http.request.max-start-delay" = 5;
        "network.dnsCacheExpiration" = 3600;

        "browser.contentblocking.category" = "strict";
        "browser.download.start_downloads_in_tmp_dir" = true;
        "browser.uitour.enabled" = false;
        "privacy.globalprivacycontrol.enabled" = true;
        "security.OCSP.enabled" = 0;
        "privacy.antitracking.isolateContentScriptResources" = true;
        "security.csp.reporting.enabled" = false;
        "security.ssl.treat_unsafe_negotiation_as_broken" = true;
        "browser.xul.error_pages.expert_bad_cert" = true;
        "security.tls.enable_0rtt_data" = false;
        "browser.cache.disk.enable" = false;
        "browser.privatebrowsing.forceMediaMemoryCache" = true;
        "media.memory_cache_max_size" = 65536;
        "browser.sessionstore.interval" = 60000;
        "privacy.history.custom" = true;
        "network.http.speculative-parallel-limit" = 0;
        "network.dns.disablePrefetch" = true;
        "network.dns.disablePrefetchFromHTTPS" = true;
        "browser.urlbar.speculativeConnect.enabled" = false;
        "browser.places.speculativeConnect.enabled" = false;
        "network.prefetch-next" = false;
        "browser.urlbar.trimHttps" = true;
        "browser.urlbar.untrimOnUserInteraction.featureGate" = true;
        "browser.search.separatePrivateDefault.ui.enabled" = true;
        "browser.search.suggest.enabled" = false;
        "browser.urlbar.quicksuggest.enabled" = false;
        "browser.urlbar.groupLabels.enabled" = false;
        "browser.formfill.enable" = false;
        "network.IDN_show_punycode" = true;
        "dom.security.https_only_mode" = true;
        "dom.security.https_only_mode_error_page_user_suggestions" = true;
        "signon.formlessCapture.enabled" = false;
        "signon.privateBrowsingCapture.enabled" = false;
        "network.auth.subresource-http-auth-allow" = 1;
        "editor.truncate_user_pastes" = false;
        "extensions.enabledScopes" = 5;
        "network.http.referer.XOriginTrimmingPolicy" = 2;
        "pdfjs.enableScripting" = false;
        "browser.safebrowsing.downloads.remote.enabled" = false;
        "permissions.default.desktop-notification" = 2;
        "permissions.default.geo" = 2;
        "geo.provider.network.url" = "https://beacondb.net/v1/geolocate";
        "browser.search.update" = false;
        "permissions.manager.defaultsUrl" = "";
        "extensions.getAddons.cache.enabled" = false;
        "datareporting.policy.dataSubmissionEnabled" = false;
        "datareporting.healthreport.uploadEnabled" = false;
        "toolkit.telemetry.unified" = false;
        "toolkit.telemetry.enabled" = false;
        "toolkit.telemetry.server" = "data:,";
        "toolkit.telemetry.archive.enabled" = false;
        "toolkit.telemetry.newProfilePing.enabled" = false;
        "toolkit.telemetry.shutdownPingSender.enabled" = false;
        "toolkit.telemetry.updatePing.enabled" = false;
        "toolkit.telemetry.bhrPing.enabled" = false;
        "toolkit.telemetry.firstShutdownPing.enabled" = false;
        "toolkit.telemetry.coverage.opt-out" = true;
        "toolkit.coverage.opt-out" = true;
        "toolkit.coverage.endpoint.base" = "";
        "browser.newtabpage.activity-stream.feeds.telemetry" = false;
        "browser.newtabpage.activity-stream.telemetry" = false;
        "datareporting.usage.uploadEnabled" = false;
        "app.shield.optoutstudies.enabled" = false;
        "app.normandy.enabled" = false;
        "app.normandy.api_url" = "";
        "nimbus.rollouts.enabled" = false;
        "breakpad.reportURL" = "";
        "browser.tabs.crashReporting.sendReport" = false;
        "browser.crashReports.unsubmittedCheck.enabled" = false;

        "extensions.getAddons.showPane" = false;
        "extensions.htmlaboutaddons.recommendations.enabled" = false;
        "browser.discovery.enabled" = false;
        "browser.shell.checkDefaultBrowser" = false;
        "browser.newtabpage.activity-stream.asrouter.userprefs.cfr.addons" = false;
        "browser.newtabpage.activity-stream.asrouter.userprefs.cfr.features" = false;
        "browser.preferences.moreFromMozilla" = false;
        "browser.aboutConfig.showWarning" = false;
        "browser.startup.homepage_override.mstone" = "ignore";
        "browser.aboutwelcome.enabled" = false;
        "browser.profiles.enabled" = true;
        "toolkit.legacyUserProfileCustomizations.stylesheets" = true;
        "browser.compactmode.show" = true;
        "browser.privateWindowSeparation.enabled" = false;
        "browser.ai.control.default" = "blocked";
        "browser.ml.enable" = false;
        "browser.ml.chat.enabled" = false;
        "browser.ml.chat.menu" = false;
        "browser.tabs.groups.smart.enabled" = false;
        "browser.ml.linkPreview.enabled" = false;
        "full-screen-api.transition-duration.enter" = "0 0";
        "full-screen-api.transition-duration.leave" = "0 0";
        "full-screen-api.warning.timeout" = 0;
        "browser.urlbar.trending.featureGate" = false;
        "browser.newtabpage.activity-stream.default.sites" = "";
        "browser.newtabpage.activity-stream.showSponsoredTopSites" = false;
        "browser.newtabpage.activity-stream.feeds.section.topstories" = false;
        "browser.newtabpage.activity-stream.showSponsored" = false;
        "browser.newtabpage.activity-stream.showSponsoredCheckboxes" = false;
        "browser.download.manager.addToRecentDocs" = false;
        "browser.download.open_pdf_attachments_inline" = true;
        "browser.bookmarks.openInTabClosesMenu" = false;
        "findbar.highlightAll" = true;

        "apz.overscroll.enabled" = true;
        "general.smoothScroll" = true;
        "general.smoothScroll.msdPhysics.continuousMotionMaxDeltaMS" = 12;
        "general.smoothScroll.msdPhysics.enabled" = true;
        "general.smoothScroll.msdPhysics.motionBeginSpringConstant" = 600;
        "general.smoothScroll.msdPhysics.regularSpringConstant" = 650;
        "general.smoothScroll.msdPhysics.slowdownMinDeltaMS" = 25;
        "general.smoothScroll.msdPhysics.slowdownMinDeltaRatio" = "2";
        "general.smoothScroll.msdPhysics.slowdownSpringConstant" = 250;
        "general.smoothScroll.currentVelocityWeighting" = "1";
        "general.smoothScroll.stopDecelerationWeighting" = "1";
        "mousewheel.default.delta_multiplier_y" = 300;
      };

      librewolfOverrides = {
        "librewolf.webgl.prompt" = false;
        "middlemouse.paste" = false;
        "general.autoScroll" = true;
        "privacy.resistFingerprinting" = false;
        "network.captive-portal-service.enabled" = true;
        "network.connectivity-service.enabled" = true;
        "captivedetect.canonicalURL" = "http://detectportal.firefox.com/canonical.html";
        "privacy.sanitize.sanitizeOnShutdown" = false;
        "browser.download.useDownloadDir" = true;
      };

      myOverrides = {
        "browser.contentblocking.category" = "standard";
        "permissions.default.geo" = 0;
        "permissions.default.desktop-notification" = 0;
        "browser.search.suggest.enabled" = true;
        "privacy.userContext.enabled" = true;
        "signon.rememberSignons" = false;
        "extensions.formautofill.addresses.enabled" = false;
        "extensions.formautofill.creditCards.enabled" = false;
        "security.webauth.webauthn" = false;
        "browser.newtabpage.activity-stream.feeds.topsites" = false;
        "browser.newtabpage.activity-stream.showWeather" = false;
        "browser.urlbar.suggest.topsites" = false;
        "security.cert_pinning.enforcement_level" = 2;
        "dom.serviceWorkers.privateBrowsing.enabled" = false;
        "privacy.restrict3rdpartystorage.heuristic.navigation" = false;
        "privacy.restrict3rdpartystorage.heuristic.opened_window_after_interaction" = false;
        "browser.toolbars.bookmarks.visibility" = "never";
      };
    in
    lib.mkIf (!osConfig.dendrix.isWSL) {
      programs.librewolf = {
        enable = true;
        profiles.default = {
          name = "default";
          id = 0;
          isDefault = true;
          path = "default";
          search = {
            force = true;
            default = "ddg";
            privateDefault = "ddg";
            engines = {
              nix-packages = {
                name = "Nix Packages";
                urls = [
                  {
                    template = "https://search.nixos.org/packages";
                    params = [
                      {
                        name = "type";
                        value = "packages";
                      }
                      {
                        name = "query";
                        value = "{searchTerms}";
                      }
                    ];
                  }
                ];
                icon = "${pkgs.nixos-icons}/share/icons/hicolor/scalable/apps/nix-snowflake.svg";
                definedAliases = [ "@np" ];
              };

              nixos-wiki = {
                name = "NixOS Wiki";
                urls = [ { template = "https://wiki.nixos.org/w/index.php?search={searchTerms}"; } ];
                iconMapObj."16" = "https://wiki.nixos.org/favicon.ico";
                definedAliases = [ "@nw" ];
              };
            };
          };
          extensions = {
            force = true;
            packages = with pkgs.nur.repos.rycee.firefox-addons; [
              ublock-origin
              bitwarden
              violentmonkey
              sponsorblock
              stylus
              clearurls
            ];
            settings."uBlock0@raymondhill.net".settings = {
              selectedFilterLists = [
                "ublock-filters"
                "ublock-badware"
                "ublock-privacy"
                "ublock-unbreak"
                "ublock-quick-fixes"
              ];
            };
          };
          # Dendrix base24 browser chrome styling (requires toolkit.legacyUserProfileCustomizations.stylesheets = true).
          userChrome = ''
            :root {
              color-scheme: ${chromeScheme};
              --lw-bg-crust: ${crust};
              --lw-bg-mantle: ${mantle};
              --lw-bg-base: ${base};
              --lw-surface: ${surface0};
              --lw-border: ${surface1};
              --lw-text: ${text};
              --lw-text-muted: ${subtext0};
              --lw-accent: ${accent};
              --lw-accent-hover: ${accentHover};
              --lw-accent-ink: ${accentInk};
            }

            /* Main toolbars, tab strip, and bookmarks bar */
            #navigator-toolbox,
            #TabsToolbar,
            #nav-bar,
            #PersonalToolbar {
              background-color: var(--lw-bg-mantle) !important;
              color: var(--lw-text) !important;
              border-color: var(--lw-border) !important;
            }

            /* Active tab surface */
            .tabbrowser-tab[selected="true"] .tab-background {
              background: var(--lw-bg-base) !important;
              border-color: var(--lw-accent) !important;
            }

            /* URL bar & selected dropdown rows */
            #urlbar-background {
              background-color: var(--lw-bg-crust) !important;
              border-color: var(--lw-border) !important;
              color: var(--lw-text) !important;
            }

            .urlbarView-row[selected] {
              background-color: var(--lw-accent) !important;
              color: var(--lw-accent-ink) !important;
            }

            /* Toolbar button hover states */
            toolbarbutton:hover .toolbarbutton-icon {
              background-color: var(--lw-surface) !important;
            }
          '';
          settings = lib.mkMerge [
            betterfoxSettings
            librewolfOverrides
            myOverrides
          ];
        };
      };

      home.persistence."/persist" = lib.mkIf osConfig.dendrix.hasImpermanence {
        directories = [
          ".librewolf"
          ".cache/librewolf"
        ];
      };
    };
}
