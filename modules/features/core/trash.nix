{
  flake.modules.homeManager.trash = {pkgs,lib,...}: {
    
    home = {sessionVariables = {
      ELECTRON_TRASH = "trash-cli";
    };
      packages = [pkgs.
      trash-cli];
  };};
}