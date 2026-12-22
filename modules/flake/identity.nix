# Personal identity for this flake. Forks: edit the values below.
{ lib, ... }:
let
  inherit (lib) mkOption types;
in
{
  options.identity = {
    userName = mkOption {
      type = types.str;
      description = "Login name of the primary user on every host";
    };

    git = {
      name = mkOption {
        type = types.str;
        description = "Author name for Git and Jujutsu commits";
      };
      email = mkOption {
        type = types.str;
        description = "Author email for Git and Jujutsu commits";
      };
    };

    cachix = mkOption {
      type = types.nullOr (
        types.submodule {
          options = {
            name = mkOption {
              type = types.str;
              description = "Cachix cache name";
            };
            publicKey = mkOption {
              type = types.str;
              description = "Cachix cache signing public key";
            };
          };
        }
      );
      default = null;
      description = "Personal Cachix cache added as a substituter; null to disable";
    };
  };

  config.identity = {
    userName = "ell";
    git = {
      name = "ell0uz";
      email = "ell@ell0.uz";
    };
    cachix = {
      name = "ell-nixos-config";
      publicKey = "ell-nixos-config.cachix.org-1:7MA/IeHeeLTUSLzYWkPCe37NHp/DOUmESe5bry+pit8=";
    };
  };
}
