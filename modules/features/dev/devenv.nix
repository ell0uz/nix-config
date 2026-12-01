# devenv.sh
{
  flake.modules.homeManager.devenv =
    { osConfig, lib, ... }:
    {
      programs.devenv.enable = true;

      # Activation happens in-place via direnv (`use devenv` in each project's
      # .envrc): devenv 2.x's fish hook wraps the shell in a pty proxy that
      # hides agents from herdr and needed caller-pwd workarounds.
      home.persistence."/persist" =
        lib.mkIf (osConfig.dendrix.hasImpermanence && !osConfig.dendrix.isWSL)
          {
            directories = [
              ".local/share/direnv"
              ".local/share/devenv"
            ];
          };
    };
}
