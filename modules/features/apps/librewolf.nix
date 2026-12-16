{
  flake.modules.homeManager.librewolf =
    {
      osConfig,
      lib,
      pkgs,
      ...
    }:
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
          settings = {
            browser = {
              toolbars.bookmarks.visibility = "never";
              uidensity = 1;
            };
            webgl.disabled = false;
            middlemouse.paste = false;
            general.autoScroll = true;
            privacy.resistFingerprinting = false;
            security.OCSP.require = false;
          };
        };
      };

      home.persistence."/persist" = lib.mkIf osConfig.dendrix.hasImpermanence {
        directories = [
          ".config/librewolf/librewolf"
          ".librewolf"
          ".cache/librewolf"
        ];
      };
    };
}
