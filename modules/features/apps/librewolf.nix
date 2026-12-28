{
  flake.modules.homeManager.librewolf =
    {
      osConfig,
      lib,
      pkgs,
      ...
    }:
    let
      betterfoxSettings = lib.mapAttrs (_: lib.mkDefault) {
        # Betterfox baseline preferences (all wrapped with lib.mkDefault)

        #
        /*
          You may copy+paste this file and use it as it is.

          If you make changes to your about:config while the program is running, the
          changes will be overwritten by the user.js when the application restarts.

          To make lasting changes to preferences, you will have to edit the user.js.
        */

        /*
          ***************************************************************************
          Betterfox                                                                *
          "Ad meliora"                                                             *
          version: 154                                                             *
          url: https://github.com/yokoffing/Betterfox                              *
          ****************************************************************************
        */

        /*
          ***************************************************************************
          SECTION: FASTFOX                                                         *
          ****************************************************************************
        */
        # * GENERAL **
        "gfx.content.skia-font-cache-size" = 20;
        "content.notify.interval" = 100000;

        # * GFX **
        "gfx.canvas.accelerated.cache-size" = 512;

        # * MEDIA CACHE **
        "media.cache_readahead_limit" = 3600;
        "media.cache_resume_threshold" = 1800;

        # * IMAGE CACHE **
        "image.mem.decode_bytes_at_a_time" = 32768;

        # * NETWORKING **
        "network.buffer.cache.size" = 65535;
        "network.buffer.cache.count" = 48;
        "network.http.max-connections" = 1800;
        "network.http.max-persistent-connections-per-server" = 10;
        "network.http.max-urgent-start-excessive-connections-per-host" = 5;
        "network.http.request.max-start-delay" = 5;
        "network.dnsCacheExpiration" = 3600;

        /*
          ***************************************************************************
          SECTION: SECUREFOX                                                       *
          ****************************************************************************
        */
        # * TRACKING PROTECTION **
        "browser.contentblocking.category" = "strict";
        "browser.download.start_downloads_in_tmp_dir" = true;
        "browser.uitour.enabled" = false;
        "privacy.globalprivacycontrol.enabled" = true;

        # * OCSP & CERTS / HPKP **
        "security.OCSP.enabled" = 0;
        "privacy.antitracking.isolateContentScriptResources" = true;
        "security.csp.reporting.enabled" = false;

        # * SSL / TLS **
        "security.ssl.treat_unsafe_negotiation_as_broken" = true;
        "browser.xul.error_pages.expert_bad_cert" = true;
        "security.tls.enable_0rtt_data" = false;

        # * DISK AVOIDANCE **
        "browser.cache.disk.enable" = false;
        "browser.privatebrowsing.forceMediaMemoryCache" = true;
        "media.memory_cache_max_size" = 65536;
        "browser.sessionstore.interval" = 60000;

        # * SHUTDOWN & SANITIZING **
        "privacy.history.custom" = true;

        # * SPECULATIVE LOADING **
        "network.http.speculative-parallel-limit" = 0;
        "network.dns.disablePrefetch" = true;
        "network.dns.disablePrefetchFromHTTPS" = true;
        "browser.urlbar.speculativeConnect.enabled" = false;
        "browser.places.speculativeConnect.enabled" = false;
        "network.prefetch-next" = false;

        # * SEARCH / URL BAR **
        "browser.urlbar.trimHttps" = true;
        "browser.urlbar.untrimOnUserInteraction.featureGate" = true;
        "browser.search.separatePrivateDefault.ui.enabled" = true;
        "browser.search.suggest.enabled" = false;
        "browser.urlbar.quicksuggest.enabled" = false;
        "browser.urlbar.groupLabels.enabled" = false;
        "browser.formfill.enable" = false;
        "network.IDN_show_punycode" = true;

        # * HTTPS-ONLY MODE **
        "dom.security.https_only_mode" = true;
        "dom.security.https_only_mode_error_page_user_suggestions" = true;

        # * PASSWORDS **
        "signon.formlessCapture.enabled" = false;
        "signon.privateBrowsingCapture.enabled" = false;
        "network.auth.subresource-http-auth-allow" = 1;
        "editor.truncate_user_pastes" = false;

        # * EXTENSIONS **
        "extensions.enabledScopes" = 5;

        # * HEADERS / REFERRERS **
        "network.http.referer.XOriginTrimmingPolicy" = 2;

        # * VARIOUS **
        "pdfjs.enableScripting" = false;

        # * SAFE BROWSING **
        "browser.safebrowsing.downloads.remote.enabled" = false;

        # * MOZILLA **
        "permissions.default.desktop-notification" = 2;
        "permissions.default.geo" = 2;
        "geo.provider.network.url" = "https://beacondb.net/v1/geolocate";
        "browser.search.update" = false;
        "permissions.manager.defaultsUrl" = "";
        "extensions.getAddons.cache.enabled" = false;

        # * TELEMETRY **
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

        # * EXPERIMENTS **
        "app.shield.optoutstudies.enabled" = false;
        "app.normandy.enabled" = false;
        "app.normandy.api_url" = "";
        "nimbus.rollouts.enabled" = false;

        # * CRASH REPORTS **
        "breakpad.reportURL" = "";
        "browser.tabs.crashReporting.sendReport" = false;
        "browser.crashReports.unsubmittedCheck.enabled" = false;

        /*
          ***************************************************************************
          SECTION: PESKYFOX                                                        *
          ****************************************************************************
        */
        # * MOZILLA UI **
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

        # * THEME ADJUSTMENTS **
        "toolkit.legacyUserProfileCustomizations.stylesheets" = true;
        "browser.compactmode.show" = true;
        "browser.privateWindowSeparation.enabled" = false; # WINDOWS

        # * AI **
        "browser.ai.control.default" = "blocked";
        "browser.ml.enable" = false;
        "browser.ml.chat.enabled" = false;
        "browser.ml.chat.menu" = false;
        "browser.tabs.groups.smart.enabled" = false;
        "browser.ml.linkPreview.enabled" = false;

        # * FULLSCREEN NOTICE **
        "full-screen-api.transition-duration.enter" = "0 0";
        "full-screen-api.transition-duration.leave" = "0 0";
        "full-screen-api.warning.timeout" = 0;

        # * URL BAR **
        "browser.urlbar.trending.featureGate" = false;

        # * NEW TAB PAGE **
        "browser.newtabpage.activity-stream.default.sites" = "";
        "browser.newtabpage.activity-stream.showSponsoredTopSites" = false;
        "browser.newtabpage.activity-stream.feeds.section.topstories" = false;
        "browser.newtabpage.activity-stream.showSponsored" = false;
        "browser.newtabpage.activity-stream.showSponsoredCheckboxes" = false;

        # * DOWNLOADS **
        "browser.download.manager.addToRecentDocs" = false;

        # * PDF **
        "browser.download.open_pdf_attachments_inline" = true;

        # * TAB BEHAVIOR **
        "browser.bookmarks.openInTabClosesMenu" = false;
        "findbar.highlightAll" = true;

        /*
          ***************************************************************************
          SECTION: SMOOTHFOX                                                       *
          ****************************************************************************
        */
        # visit https://github.com/yokoffing/Betterfox/blob/main/Smoothfox.js
        # Enter your scrolling overrides below this line:

        /*
          * ***************************************************************************************
          * OPTION: NATURAL SMOOTH SCROLLING V3 [MODIFIED]                                      *
          * ****************************************************************************************
        */
        # credit: https://github.com/AveYo/fox/blob/cf56d1194f4e5958169f9cf335cd175daa48d349/Natural%20Smooth%20Scrolling%20for%20user.js
        # recommended for 120hz+ displays
        # largely matches Chrome flags: Windows Scrolling Personality and Smooth Scrolling
        "apz.overscroll.enabled" = true; # DEFAULT NON-LINUX
        "general.smoothScroll" = true; # DEFAULT
        "general.smoothScroll.msdPhysics.continuousMotionMaxDeltaMS" = 12;
        "general.smoothScroll.msdPhysics.enabled" = true;
        "general.smoothScroll.msdPhysics.motionBeginSpringConstant" = 600;
        "general.smoothScroll.msdPhysics.regularSpringConstant" = 650;
        "general.smoothScroll.msdPhysics.slowdownMinDeltaMS" = 25;
        "general.smoothScroll.msdPhysics.slowdownMinDeltaRatio" = "2";
        "general.smoothScroll.msdPhysics.slowdownSpringConstant" = 250;
        "general.smoothScroll.currentVelocityWeighting" = "1";
        "general.smoothScroll.stopDecelerationWeighting" = "1";
        "mousewheel.default.delta_multiplier_y" = 300; # 250-400; adjust this number to your liking

        # visit https://github.com/yokoffing/Betterfox/wiki/Common-Overrides
        # visit https://github.com/yokoffing/Betterfox/wiki/Optional-Hardening
        # Enter your personal overrides on myOverrides

        /*
          ***************************************************************************
          END: BETTERFOX                                                           *
          ****************************************************************************
        */

      };

      librewolfOverrides = {
        # LibreWolf-specific overrides (higher priority than betterfoxSettings)
        "librewolf.webgl.prompt" = false;
        "middlemouse.paste" = false;
        "general.autoScroll" = true;
        "privacy.resistFingerprinting" = false;
        # Check first then add
        # "security.OCSP.require" = false;
        "network.captive-portal-service.enabled" = true;
        "network.connectivity-service.enabled" = true;
        "captivedetect.canonicalURL" = "http://detectportal.firefox.com/canonical.html";
        "privacy.sanitize.sanitizeOnShutdown" = false;
        "browser.download.useDownloadDir" = true;
      };

      myOverrides = {
        # Personal overrides (highest priority among the three layers)
        # PREF: revert back to Standard ETP
        "browser.contentblocking.category" = "standard";

        # PREF: allow websites to ask you for your location
        "permissions.default.geo" = 0;

        # PREF: allow websites to ask you to receive site notifications
        "permissions.default.desktop-notification" = 0;

        # PREF: restore search engine suggestions
        "browser.search.suggest.enabled" = true;

        # PREF: enable container tabs
        "privacy.userContext.enabled" = true;

        # PREF: disable login manager
        "signon.rememberSignons" = false;

        # PREF: disable address and credit card manager
        "extensions.formautofill.addresses.enabled" = false;
        "extensions.formautofill.creditCards.enabled" = false;

        # PREF: disable passkeys
        "security.webauth.webauthn" = false;

        #  PREF: hide site shortcut thumbnails on New Tab page
        "browser.newtabpage.activity-stream.feeds.topsites" = false;
        #  PREF: hide weather on New Tab page
        "browser.newtabpage.activity-stream.showWeather" = false;

        # PREF: hide dropdown suggestions when clicking on the address bar
        "browser.urlbar.suggest.topsites" = false;

        # PREF: enforce certificate pinning
        # [ERROR] MOZILLA_PKIX_ERROR_KEY_PINNING_FAILURE
        # 1 = allow user MiTM (such as your antivirus) (default)
        # 2 = strict
        "security.cert_pinning.enforcement_level" = 2;

        # PREF: disable service workers in Private Browsing windows
        "dom.serviceWorkers.privateBrowsing.enabled" = false;

        # PREF: restrict dynamic storage access
        "privacy.restrict3rdpartystorage.heuristic.navigation" = false;
        "privacy.restrict3rdpartystorage.heuristic.opened_window_after_interaction" = false;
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
              # TODO: Install gemini-voyager and somehow legally add bypass paywalls and ad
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
            # TODO: Add Tampermonkey settings
          };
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
