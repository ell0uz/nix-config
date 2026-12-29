# Writing Wrapper Modules (`nix-wrapper-modules`)

This repository imports `inputs.wrappers.flakeModules.wrappers` in [`modules/flake/wrappers.nix`](../modules/flake/wrappers.nix). Any feature file under `modules/features/` can define `flake.wrappers.<name>` to produce:

- `self.packages.<system>.<name>` — a standalone, portable wrapped package you can run directly (`nix run .#<name>`) or install into `home.packages` / `environment.systemPackages`
- `self.wrapperModules.<name>` — an importable wrapper module form
- `config.flake.wrappers.<name>.install` — an install module for NixOS or Home Manager when a host needs per-machine overrides

Use wrappers when you want a self-contained binary with its config or runtime dependencies baked in (so `nix run .#kitty`, SDDM sessions, or cross-tool calls via `lib.getExe'` work without relying on `$PATH` or Home Manager dotfiles). Keep standard Home Manager or NixOS modules when you need systemd services, kernel modules, OS integration, host-wide daemons, or tools that manage mutable runtime state in `/etc` rather than store-baked wrapper flags.

---

## Pattern 1: Pre-built `wlib.wrapperModules.<name>` (e.g. `git`, `kitty`, `noctalia`)

`nix-wrapper-modules` ships pre-built modules under `wlib.wrapperModules.*` (including `git`, `jujutsu`, `kitty`, `noctalia`, `umbriel`, `btop`, `direnv`, `nh`, and more).

For example, configuring `git` using `config.identity.git` and `wlib.wrapperModules.git`:

```nix
# modules/features/dev/git.nix
{ config, self, ... }:
let
  inherit (config.identity) git;
in
{
  flake.wrappers.git =
    { pkgs, wlib, ... }:
    {
      imports = [ wlib.wrapperModules.git ];

      runtimePkgs = [ pkgs.git-lfs ];
      settings = {
        user = {
          inherit (git) name email;
        };
        init.defaultBranch = "main";
        pull.rebase = true;
      };
    };

  flake.modules.homeManager.git =
    { pkgs, ... }:
    {
      home.packages = [
        self.packages.${pkgs.stdenv.hostPlatform.system}.git
      ];
    };
}
```

### Existing repo examples

- **Nixpkgs package**: [`modules/features/shell/kitty.nix`](../modules/features/shell/kitty.nix) wraps `pkgs.kitty` via `wlib.wrapperModules.kitty`.
- **Flake-input package**: [`modules/features/desktop/noctalia/default.nix`](../modules/features/desktop/noctalia/default.nix) sets `package = inputs.noctalia.packages.${pkgs.stdenv.hostPlatform.system}.default;` and wraps it via `wlib.wrapperModules.noctalia`.

---

## Pattern 2: Custom wrapper with `wlib.modules.default` (e.g. `jjui`)

When an application does not have a pre-built `wlib.wrapperModules.<name>` module—or you want your own custom options—import `wlib.modules.default` and use `constructFiles`, `env`, and `flags`.

For example, wrapping `jjui` with a custom `config.toml` generated in the Nix store and passed via an environment variable:

```nix
# modules/features/dev/jjui.nix
{ self, ... }:
{
  flake.wrappers.jjui =
    {
      config,
      lib,
      pkgs,
      wlib,
      ...
    }:
    let
      tomlFormat = pkgs.formats.toml { };
    in
    {
      imports = [ wlib.modules.default ];

      options.settings = lib.mkOption {
        inherit (tomlFormat) type;
        default = { };
        description = "Configuration written to jjui's generated config.toml.";
      };

      config = {
        package = lib.mkDefault pkgs.jjui;

        constructFiles.jjuiConfig = {
          relPath = "config.toml";
          content = builtins.readFile (tomlFormat.generate "jjui-config.toml" config.settings);
        };

        # Pass a directory or file flag/env depending on what the CLI expects
        env.JJUI_CONFIG_DIR = lib.mkIf (config.settings != { }) "${placeholder "out"}";

        settings = {
          revisions.template = "builtin_log_compact";
        };
      };
    };

  flake.modules.homeManager.jjui =
    { pkgs, ... }:
    {
      home.packages = [
        self.packages.${pkgs.stdenv.hostPlatform.system}.jjui
      ];
    };
}
```

### Core `wlib.modules.default` options

| Option | Purpose |
| --- | --- |
| `package` | Base derivation to wrap (defaults from `wlib.wrapperModules.*`, or set explicitly) |
| `runtimePkgs` | Extra runtime dependencies added to `PATH` inside the wrapper |
| `env` | Attribute set of environment variables exported by the wrapper |
| `flags` | Command-line flags always passed to the wrapped binary |
| `flagSeparator` | Flag/value separator (`" "` by default, or `"="`) |
| `constructFiles` | Files built inside the wrapper output (`${placeholder "out"}/<relPath>`) |
| `passthru` | Attributes forwarded on the wrapper derivation (e.g., `providedSessions`) |

---

## Pattern 3: Per-host overrides (`.install` + NixOS modules)

When hosts need different settings on top of a shared wrapper (such as monitor layouts on `umbreon`), import `config.flake.wrappers.<name>.install` inside a NixOS or Home Manager module instead of installing `self.packages` directly:

1. Define shared defaults in `flake.wrappers.<name>` (e.g. [`modules/features/desktop/umbriel/`](../modules/features/desktop/umbriel/default.nix)).
2. Import `config.flake.wrappers.<name>.install` in `flake.modules.nixos.<name>` and enable `wrappers.<name>.enable = true;`.
3. Set host-specific options in `modules/_hosts/<host>/default.nix` (e.g. `wrappers.umbriel.settings.output.eDP-1 = { ... };` in [`modules/_hosts/umbreon/default.nix`](../modules/_hosts/umbreon/default.nix)).
4. Pass `config.wrappers.<name>.wrapper` to any NixOS service option that needs the wrapped binary (such as `programs.umbriel.package = config.wrappers.umbriel.wrapper;`).

---

## Pattern 4: Calling wrapped tools from another wrapper

Inside `flake.wrappers.<name>`, reference other wrapped packages via `self.packages.${pkgs.stdenv.hostPlatform.system}.<other>` and `lib.getExe'`:

```nix
{ lib, self, ... }:
{
  flake.wrappers.umbriel =
    { pkgs, ... }:
    let
      inherit (pkgs.stdenv.hostPlatform) system;
      kittyExe = lib.getExe' self.packages.${system}.kitty "kitty";
      noctaliaExe = lib.getExe' self.packages.${system}.noctalia "noctalia";
    in
    {
      settings.general.autostart = [ noctaliaExe ];
      settings.keybinds."Mod+Return".action = "spawn ${kittyExe}";
    };
}
```

This avoids depending on `$PATH` when a compositor starts from SDDM or a TTY.

---

## Platform exclusions (`perSystem`)

Because [`modules/flake/system.nix`](../modules/flake/system.nix) targets `x86_64-linux` and `aarch64-linux`, raw local packages (`nick`, `aorus-mux`, `aorus-fan`) are excluded from auto-exported wrapper packages unconditionally (they are exported from `modules/packages/<name>/default.nix`), and Linux-only wrappers are excluded on any non-Linux system in [`modules/flake/wrappers.nix`](../modules/flake/wrappers.nix):

```nix
perSystem =
  { system, ... }:
  {
    wrappers.packages = {
      # Raw packages are exported by modules/packages/<name>/default.nix
      nick = true;
      aorus-mux = true;
      aorus-fan = true;
    }
    // lib.optionalAttrs (!(lib.hasSuffix "-linux" system)) {
      noctalia = true;
      umbriel = true;
      wlr-which-key = true;
      # ...other Linux-only wrappers
    };
  };
```

If you add another Linux-only wrapper or a local package exported under `modules/packages/`, add `<name> = true;` in the matching section.

---

## Testing and running wrappers

```sh
# Run a wrapped app directly without installing it
nix run .#kitty

# Build a wrapped package closure
nix build .#noctalia --no-link

# Evaluate host configurations that consume wrappers
just eval-host umbreon
just eval-host winpooter
```
