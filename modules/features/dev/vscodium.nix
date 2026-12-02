{
  flake.modules.homeManager.vscodium =
    {
      osConfig,
      lib,
      pkgs,
      ...
    }:
    lib.mkIf (!osConfig.dendrix.isWSL) {
      programs.vscodium = {
        enable = true;
        # extensions = with pkgs.vscode-extensions; [ ];
        # userSettings = { };
      };

      home.persistence."/persist" =
        lib.mkIf (osConfig.dendrix.hasImpermanence && !osConfig.dendrix.isWSL)
          {
            directories = [
              ".config/VSCodium"
              ".vscode-oss"
              ".vscode-oss-shared"
            ];
          };
    };
}
