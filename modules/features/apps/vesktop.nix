{
  flake.modules.homeManager.vesktop =
    {
      lib,
      pkgs,
      osConfig,
      ...
    }:
    lib.mkIf (!osConfig.dendrix.isWSL) {
      programs.vesktop = {
        enable = true;
        # Electron only auto-detects libsecret on GNOME/KDE; Umbriel would fall back to plaintext
        # Overridable because the Home Manager module calls package.override
        package = lib.makeOverridable (
          args:
          let
            vesktop = pkgs.vesktop.override args;
          in
          pkgs.symlinkJoin {
            inherit (vesktop) name meta;
            paths = [ vesktop ];
            nativeBuildInputs = [ pkgs.makeWrapper ];
            postBuild = ''
              wrapProgram $out/bin/vesktop --add-flags "--password-store=gnome-libsecret"
            '';
          }
        ) { };
      };
    };
}
