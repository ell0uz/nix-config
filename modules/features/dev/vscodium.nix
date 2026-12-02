{
  flake.modules.homeManager.vscodium =
    {
      osConfig,
      lib,
      pkgs,
      ...
    }:
    {
      programs.vscode = {
        enable = true;
        package = pkgs.vscodium;
        # extensions = with pkgs.vscode-extensions; [ ];
        # userSettings = { };
      };

      home.persistence."/persist" =
        lib.mkIf (osConfig.dendrix.hasImpermanence && !osConfig.dendrix.isWSL)
          {
            directories = [
              ".config/VSCodium"
              ".vscode-oss"
            ];
          };
    };
}
