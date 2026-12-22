{
  flake.modules.homeManager.trash = { pkgs, ... }: {

    home = {
      sessionVariables = {
        ELECTRON_TRASH = "trash-cli";
      };
      packages = [
        pkgs.trash-cli
      ];
    };
  };
}
