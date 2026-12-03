{
  flake.modules.homeManager.dev-tools = { pkgs, ... }: {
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
    ];
  };
}
