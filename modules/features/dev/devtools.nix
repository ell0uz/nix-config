{
  flake.modules.homeManager.devtools = { pkgs, ... }: {
    home.packages = with pkgs; [
      nixd
      nil
      nixfmt
      alejandra
      nix-tree
      nix-init
      ripgrep
      fzf
      fd
      nurl
    ];
  };
}
