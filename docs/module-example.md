# Adding a feature or application

This guide explains where to put application and service settings in this repository, how feature modules reach a machine, and how to check a change before applying it.

## Choose where the setting belongs

Use a **Home Manager module** for programs and packages in a user's environment. Use a **NixOS module** for system-wide packages, hardware settings, and operating-system services. A feature can define both when it really needs both, but most applications only need one.

| Configuration | Module class | Existing example |
| --- | --- | --- |
| User application or CLI tool | `flake.modules.homeManager` | `witr`, `nh`, `librewolf` |
| System-wide package or service | `flake.modules.nixos` | `eza`, `starship` |
| Machine-specific settings | `modules/_hosts/<host>/` | `modules/_hosts/umbreon/` |

Search `modules/features/` before adding something. If the feature already exists, change that module rather than adding a duplicate.

## How modules are loaded

Shared features are kept in folders under `modules/features/`:

```text
modules/features/apps/       User-facing desktop & media apps
modules/features/cli/        CLI and TUI utilities
modules/features/core/       OS and system foundation
modules/features/desktop/    Wayland compositor, shell, display manager
modules/features/dev/        Development tools
modules/features/hardware/   Hardware, drivers & fan control
modules/features/security/   Auth, privilege escalation & keyrings
modules/features/services/   Local network and background services
modules/features/shell/      Shells, prompts & terminals
modules/features/theme/      Base24 (dendrix) palette, fonts, cursor, icons, GTK/Qt & specialisations
```

A feature file exports configuration through `flake.modules`. For example:

```nix
{
  flake.modules.homeManager.my-tool = { pkgs, ... }: {
    home.packages = [ pkgs.hello ];
  };
}
```

`flake.nix` uses import-tree to discover modules. Names beginning with `_` are excluded, so `modules/_example/` contains examples but does not enable them. Host files under `modules/_hosts/` are also outside the shared feature tree; `modules/flake/hosts.nix` selects the host directory for each machine.

The builder in `modules/_lib/mkhost.nix` adds all discovered NixOS modules to each host and shares all discovered Home Manager modules with each host's Home Manager configuration. As a result, a feature under `modules/features/` is generally composed into every host. The module name does not select a machine. Use a host condition when the feature should not apply everywhere.

## Home Manager: install a CLI package

Use `home.packages` for a package that does not need a Home Manager program module. The existing `witr` module uses this pattern:

```nix
{
  flake.modules.homeManager.witr = { pkgs, ... }: {
    home.packages = [ pkgs.witr ];
  };
}
```

`witr` is already configured at `modules/features/cli/witr.nix`. For a new tool, replace `pkgs.witr` with a package attribute that exists in this repository's locked nixpkgs input.

## Home Manager: configure a program

When Home Manager provides a module for an application, configure its options there. This is the basic shape used by the existing Git feature:

```nix
{
  flake.modules.homeManager.git = {
    programs.git = {
      enable = true;
      settings = {
        init.defaultBranch = "main";
        pull.rebase = true;
      };
    };
  };
}
```

Git is already configured in `modules/features/dev/git.nix`; this example shows the pattern, not a second Git module to add. Check the target program's Home Manager options before using them.

## Browser: host condition and persistent settings

The existing LibreWolf feature is configured for non-WSL machines, reads `osConfig.dendrix.colors` for its `userChrome`, and keeps the browser profile and cache under `/persist` when impermanence is enabled:

```nix
{
  flake.modules.homeManager.librewolf =
    { osConfig, lib, ... }:
    lib.mkIf (!osConfig.dendrix.isWSL) {
      programs.librewolf = {
        enable = true;
        profiles.default.isDefault = true;
      };

      home.persistence."/persist" = lib.mkIf osConfig.dendrix.hasImpermanence {
        directories = [
          ".librewolf"
          ".cache/librewolf"
        ];
      };
    };
}
```

This feature already exists in `modules/features/apps/librewolf.nix`. For another browser, use that application's actual program options and profile path. Persistence entries are relative to the user's home directory; persist the data the app needs, not caches by default. For a combined NixOS + Home Manager non-WSL feature example, see `modules/features/apps/gaming.nix`.

## Development: conditionally configure an editor

The VSCodium feature is skipped on WSL and saves its configuration on impermanent hosts:

```nix
{
  flake.modules.homeManager.vscodium =
    { osConfig, lib, ... }:
    lib.mkIf (!osConfig.dendrix.isWSL) {
      programs.vscodium.enable = true;

      home.persistence."/persist" = lib.mkIf osConfig.dendrix.hasImpermanence {
        directories = [
          ".config/VSCodium"
          ".vscode-oss"
          ".vscode-oss-shared"
        ];
      };
    };
}
```

See `modules/features/dev/vscodium.nix` for the current module. In Home Manager, use `osConfig` to read host options from the surrounding NixOS configuration. Only add a condition when there is a real host requirement.

## Desktop: import a flake Home Manager module

When an upstream flake provides its own Home Manager or NixOS module, import it inside the corresponding `flake.modules.*` attribute. Noctalia is one example in this repository:

```nix
{ inputs, ... }:
{
  flake.modules.homeManager.noctalia =
    { osConfig, lib, ... }:
    {
      imports = [ inputs.noctalia.homeModules.default ];

      config = lib.mkIf (!osConfig.dendrix.isWSL) {
        programs.noctalia = {
          enable = true;
          settings.theme.mode = "dark";
        };
      };
    };
}
```

The full configuration is in `modules/features/desktop/noctalia/default.nix`. For custom apps and wrappers, read `config.dendrix.colors` / `osConfig.dendrix.colors` (and `dendrix.colorsSemantic`) directly, as in `modules/features/desktop/wlr-which-key.nix` and `modules/features/shell/starship.nix`.

## NixOS: system package or service

Add a package to `environment.systemPackages` when it should be available system-wide. The NixOS part of the existing btop feature is:

```nix
{
  flake.modules.nixos.btop = { pkgs, ... }: {
    environment.systemPackages = [ pkgs.btop ];
  };
}
```

The btop feature also enables the program in Home Manager. That is appropriate for its current setup, but does not mean every new application should be installed in both places.

Services belong in a NixOS module. For example, NixOS provides fstrim for periodic trimming on supported SSD storage:

```nix
{
  flake.modules.nixos.ssd-trim = { ... }: {
    services.fstrim.enable = true;
  };
}
```

This is an example, not a service currently configured by this repository. Check that a service is suitable for the machine and verify its option in the locked NixOS modules before enabling it.

## Host options

Host options are defined in `modules/_lib/dendrix-options.nix` and set for each machine in `modules/flake/hosts.nix`. Existing examples include `dendrix.isWSL`, `dendrix.hasImpermanence`, `dendrix.hasNvidia`, and `dendrix.hasIntel`.

In NixOS modules, use `config` to read host options. For example:

```nix
{
  flake.modules.nixos.example-service =
    { config, lib, ... }:
    lib.mkIf (!config.dendrix.isWSL) {
      services.fstrim.enable = true;
    };
}
```

Do not use an unrelated option as a shortcut for selecting hosts. If a feature needs a new opt-in, define a typed option with a safe default and set it only for the intended host.

## Add and check a feature

1. Choose a category, such as `modules/features/apps/my-app.nix` or `modules/features/dev/my-tool.nix`.
2. Export a descriptive module name that matches the feature, for example `flake.modules.homeManager.my-app`.
3. Use a host condition if the feature is not appropriate for every machine.
4. Check package names, module options, and any persistence paths against the locked inputs and application documentation.
5. Format and evaluate the configuration from the repository root:

```sh
nix fmt
just test
just eval-host umbreon
```

`just eval-host` accepts a host configured in `modules/flake/hosts.nix`; this repository currently defines `umbreon` and `winpooter`. Evaluate each host that should receive the feature. Evaluation catches many Nix configuration errors, but it does not determine whether an application or service is appropriate for a particular machine.
