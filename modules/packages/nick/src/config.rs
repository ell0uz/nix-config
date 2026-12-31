use std::collections::BTreeMap;
use std::fs::{self, OpenOptions};
use std::io::Write;
use std::os::unix::fs::OpenOptionsExt;
use std::path::{Path, PathBuf};

use anyhow::{Context, Result, bail};
use serde::{Deserialize, Serialize};

use crate::theme::ThemeConfig;

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct DefaultsConfig {
    #[serde(default = "default_host")]
    pub host: String,
    #[serde(default)]
    pub specialisation: Option<String>,
    #[serde(default = "default_flake")]
    pub flake_ref: String,
    #[serde(default = "default_true")]
    pub require_confirm: bool,
    #[serde(default)]
    pub repo_root: Option<PathBuf>,
    #[serde(default)]
    pub editor: Option<String>,
    #[serde(default)]
    pub pager: Option<String>,
}

fn default_host() -> String {
    "umbreon".into()
}
fn default_flake() -> String {
    ".".into()
}
fn default_true() -> bool {
    true
}

impl Default for DefaultsConfig {
    fn default() -> Self {
        Self {
            host: default_host(),
            specialisation: None,
            flake_ref: default_flake(),
            require_confirm: true,
            repo_root: None,
            editor: None,
            pager: None,
        }
    }
}

pub fn expand_tilde(path: &Path) -> PathBuf {
    if let Ok(rest) = path.strip_prefix("~")
        && let Some(home) = dirs::home_dir()
    {
        return home.join(rest);
    }
    path.to_path_buf()
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct CommandDef {
    pub id: String,
    #[serde(default = "default_group")]
    pub group: String,
    pub label: String,
    pub cmd: String,
    #[serde(default)]
    pub mutating: bool,
    #[serde(default)]
    pub description: String,
}

fn default_group() -> String {
    "custom".into()
}

impl CommandDef {
    pub fn resolve(&self, flake_ref: &str, host: &str, spec: Option<&str>) -> String {
        let active_spec = spec
            .map(str::trim)
            .filter(|s| !s.is_empty() && *s != "default");
        let spec_name = active_spec.unwrap_or("default");
        let nh_spec = active_spec.map(|s| format!("-s {s} ")).unwrap_or_default();
        let rebuild_spec = active_spec
            .map(|s| format!("--specialisation {s} "))
            .unwrap_or_default();
        self.cmd
            .replace("{flake}", flake_ref)
            .replace("{host}", host)
            .replace("{spec}", spec_name)
            .replace("{nh_spec}", &nh_spec)
            .replace("{rebuild_spec}", &rebuild_spec)
    }
}

pub fn builtin_commands() -> Vec<CommandDef> {
    vec![
        CommandDef {
            id: "eval-host".into(),
            group: "hosts".into(),
            label: "Evaluate host closure".into(),
            cmd: "nix eval {flake}#nixosConfigurations.{host}.config.system.build.toplevel.drvPath --raw --show-trace".into(),
            mutating: false,
            description: "Evaluate NixOS derivation path without building".into(),
        },
        CommandDef {
            id: "build-host".into(),
            group: "hosts".into(),
            label: "Build host closure".into(),
            cmd: "if command -v nh >/dev/null 2>&1; then nh os build --hostname {host} {nh_spec}{flake}; else nix build {flake}#nixosConfigurations.{host}.config.system.build.toplevel --no-link --print-build-logs; fi".into(),
            mutating: false,
            description: "Build full system closure without switching (respects selected specialisation with nh)".into(),
        },
        CommandDef {
            id: "switch-host".into(),
            group: "hosts".into(),
            label: "Switch active host".into(),
            cmd: "if command -v nh >/dev/null 2>&1; then nh os switch --hostname {host} {nh_spec}{flake}; else nixos-rebuild switch --sudo --flake {flake}#{host} {rebuild_spec}; fi".into(),
            mutating: true,
            description: "Activate target NixOS host and selected specialisation".into(),
        },
        CommandDef {
            id: "switch-spec".into(),
            group: "hosts".into(),
            label: "Switch specialisation".into(),
            cmd: concat!(
                "if [ \"{spec}\" = \"default\" ]; then ",
                    "sudo /nix/var/nix/profiles/system/bin/switch-to-configuration switch; ",
                "elif [ -x \"/nix/var/nix/profiles/system/specialisation/{spec}/bin/switch-to-configuration\" ]; then ",
                    "sudo \"/nix/var/nix/profiles/system/specialisation/{spec}/bin/switch-to-configuration\" switch; ",
                "elif command -v nh >/dev/null 2>&1; then ",
                    "nh os switch --hostname {host} {nh_spec}{flake}; ",
                "else ",
                    "nixos-rebuild switch --sudo --flake {flake}#{host} {rebuild_spec}; ",
                "fi && { ",
                    "systemctl --user start \"home-manager-$USER.service\" 2>/dev/null || true; ",
                    "if [ \"{spec}\" = \"light\" ]; then scheme=prefer-light; else scheme=prefer-dark; fi; ",
                    "command -v gsettings >/dev/null 2>&1 && gsettings set org.gnome.desktop.interface color-scheme \"$scheme\" 2>/dev/null || true; ",
                    "pkill -SIGUSR1 -x kitty 2>/dev/null || true; ",
                    "if systemctl --user is-active --quiet noctalia.service 2>/dev/null; then ",
                        "systemctl --user restart noctalia.service; ",
                    "elif pgrep -x noctalia >/dev/null 2>&1 || pgrep -x .noctalia-wrapp >/dev/null 2>&1; then ",
                        "pkill -x noctalia || pkill -x .noctalia-wrappe || true; ",
                    "elif pgrep -x noctalia >/dev/null 2>&1 || pgrep -x .noctalia-wrapp >/dev/null 2>&1; then ",
                        "pkill -x noctalia || pkill -x .noctalia-wrapp || true; ",
                        "sleep 0.5; ",
                        "setsid -f noctalia >/dev/null 2>&1 </dev/null; ",
                    "fi; ",
                    "systemctl --user restart xdg-desktop-portal-gtk.service 2>/dev/null || true; ",
                "}"
            ).into(),
            mutating: true,
            description: "Activate the picked NixOS specialisation and reload desktop themes".into(),
        },

        CommandDef {
            id: "list-specs".into(),
            group: "hosts".into(),
            label: "List built specialisations".into(),
            cmd: "ls -1 /nix/var/nix/profiles/system/specialisation 2>/dev/null || echo '(no built specialisations on this machine)'".into(),
            mutating: false,
            description: "Show NixOS specialisations available under the current system profile".into(),
        },
        CommandDef {
            id: "rollback".into(),
            group: "hosts".into(),
            label: "Rollback previous generation".into(),
            cmd: "sudo nixos-rebuild switch --rollback".into(),
            mutating: true,
            description: "Switch back to the previous NixOS generation on this machine".into(),
        },
        CommandDef {
            id: "test".into(),
            group: "maintenance".into(),
            label: "Run flake checks".into(),
            cmd: "nix flake check --no-write-lock-file".into(),
            mutating: false,
            description: "Evaluate all repository flake checks".into(),
        },
        CommandDef {
            id: "format".into(),
            group: "maintenance".into(),
            label: "Format repository".into(),
            cmd: "nix fmt".into(),
            mutating: false,
            description: "Format Nix files via treefmt-nix".into(),
        },
        CommandDef {
            id: "history".into(),
            group: "maintenance".into(),
            label: "System generation history".into(),
            cmd: "if command -v nh >/dev/null 2>&1; then nh os info; else nix profile history --profile /nix/var/nix/profiles/system; fi".into(),
            mutating: false,
            description: "Inspect recent NixOS generations".into(),
        },
        CommandDef {
            id: "inputs".into(),
            group: "maintenance".into(),
            label: "List locked pins".into(),
            cmd: "jq -r 'to_entries[] | select(.key | startswith(\"$\") | not) | \"\\(.key)\\t\\(.value.rev // \"tarball\" | .[0:10])\"' .tack/pins.lock.json | sort".into(),
            mutating: false,
            description: "Show pinned input names and locked revisions from .tack/pins.lock.json".into(),
        },
        CommandDef {
            id: "verify-store".into(),
            group: "maintenance".into(),
            label: "Verify Nix store".into(),
            cmd: "nix store verify --all".into(),
            mutating: false,
            description: "Check Nix store objects for corruption".into(),
        },
        CommandDef {
            id: "clean".into(),
            group: "maintenance".into(),
            label: "Wipe old profile history".into(),
            cmd: "sudo nix profile wipe-history --profile /nix/var/nix/profiles/system && nix profile wipe-history --profile \"${XDG_STATE_HOME:-$HOME/.local/state}/nix/profiles/home-manager\"".into(),
            mutating: true,
            description: "Delete old system and Home Manager profile generations".into(),
        },
        CommandDef {
            id: "gc".into(),
            group: "maintenance".into(),
            label: "Garbage collect (>7d)".into(),
            cmd: "sudo nix-collect-garbage --delete-older-than 7d && nix-collect-garbage --delete-older-than 7d".into(),
            mutating: true,
            description: "Remove unused system and user store paths older than 7 days".into(),
        },
        CommandDef {
            id: "update-inputs".into(),
            group: "maintenance".into(),
            label: "Update pinned inputs".into(),
            cmd: "tack update".into(),
            mutating: true,
            description: "Advance .tack/pins.lock.json entries".into(),
        },
        CommandDef {
            id: "failed-units".into(),
            group: "services".into(),
            label: "List failed systemd units".into(),
            cmd: "systemctl list-units --all --state=failed".into(),
            mutating: false,
            description: "Inspect failed systemd services on the current host".into(),
        },
        CommandDef {
            id: "aorus-fan".into(),
            group: "hardware".into(),
            label: "Launch aorus-fan console".into(),
            cmd: "if command -v aorus-fan >/dev/null 2>&1; then aorus-fan; else nix run {flake}#aorus-fan; fi".into(),
            mutating: false,
            description: "Open fan curve, thermal, PCH, and battery controller for umbreon".into(),
        },
        CommandDef {
            id: "aorus-mux".into(),
            group: "hardware".into(),
            label: "Launch aorus-mux console".into(),
            cmd: "if command -v aorus-mux >/dev/null 2>&1; then aorus-mux; else nix run {flake}#aorus-mux; fi".into(),
            mutating: false,
            description: "Open hardware GPU MUX switcher (MSHybrid vs dGPU-only) for umbreon".into(),
        },
    ]
}

pub fn default_guides() -> BTreeMap<String, String> {
    BTreeMap::from([
        ("operations".into(), "docs/operations.md".into()),
        ("recovery".into(), "docs/operations.md".into()),
        ("install".into(), "docs/install.md".into()),
        ("secrets".into(), "docs/secrets.md".into()),
        ("architecture".into(), "docs/architecture.md".into()),
        ("module-example".into(), "docs/module-example.md".into()),
        ("wrappers".into(), "docs/wrappers.md".into()),
    ])
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct AppConfig {
    #[serde(default)]
    pub theme: ThemeConfig,
    #[serde(default)]
    pub defaults: DefaultsConfig,
    #[serde(default = "default_guides")]
    pub guides: BTreeMap<String, String>,
    #[serde(default)]
    pub commands: Vec<CommandDef>,
}

impl Default for AppConfig {
    fn default() -> Self {
        Self {
            theme: ThemeConfig::default(),
            defaults: DefaultsConfig::default(),
            guides: default_guides(),
            commands: Vec::new(),
        }
    }
}

impl AppConfig {
    pub fn resolve_path(explicit: Option<&Path>) -> PathBuf {
        if let Some(p) = explicit {
            return p.to_path_buf();
        }
        let local = PathBuf::from("nick.toml");
        if local.is_file() {
            return local;
        }
        if let Some(dir) = dirs::config_dir() {
            return dir.join("nick").join("config.toml");
        }
        local
    }

    pub fn load(explicit: Option<&Path>) -> (Self, PathBuf) {
        let path = Self::resolve_path(explicit);
        let cfg = fs::read_to_string(&path)
            .ok()
            .and_then(|raw| toml::from_str::<Self>(&raw).ok())
            .unwrap_or_default();
        (cfg, path)
    }

    pub fn resolve_repo_root(&self) -> PathBuf {
        if let Some(ref raw) = self.defaults.repo_root {
            return expand_tilde(raw);
        }
        if let Ok(mut cur) = std::env::current_dir() {
            loop {
                if cur.join("flake.nix").is_file() {
                    return cur;
                }
                if !cur.pop() {
                    break;
                }
            }
        }
        std::env::current_dir().unwrap_or_else(|_| PathBuf::from("."))
    }

    pub fn resolve_editor(&self) -> String {
        if let Some(ref ed) = self.defaults.editor
            && !ed.trim().is_empty()
        {
            return ed.trim().to_string();
        }
        for var in ["VISUAL", "EDITOR"] {
            if let Ok(val) = std::env::var(var)
                && !val.trim().is_empty()
            {
                return val.trim().to_string();
            }
        }
        for candidate in ["hx", "nvim", "vim", "nano", "vi"] {
            if crate::repo::bin_available(candidate) {
                return candidate.into();
            }
        }
        "vi".into()
    }

    pub fn resolve_guide_reader(&self) -> Option<String> {
        if let Some(ref pager) = self.defaults.pager
            && !pager.trim().is_empty()
        {
            return Some(pager.trim().to_string());
        }
        for candidate in ["leaf", "glow", "bat"] {
            if crate::repo::bin_available(candidate) {
                return Some(candidate.into());
            }
        }
        None
    }

    /// Merges built-in commands with user TOML entries (matching `id` overrides built-in).
    pub fn merged_commands(&self) -> Vec<CommandDef> {
        let mut list = builtin_commands();
        for custom in &self.commands {
            if let Some(existing) = list.iter_mut().find(|c| c.id == custom.id) {
                *existing = custom.clone();
            } else {
                list.push(custom.clone());
            }
        }
        list
    }

    pub fn save_atomic(&self, path: &Path) -> Result<()> {
        if let Ok(meta) = fs::symlink_metadata(path)
            && meta.file_type().is_symlink()
        {
            bail!("refusing to write through symlink: {}", path.display());
        }
        if let Some(parent) = path.parent()
            && !parent.as_os_str().is_empty()
        {
            fs::create_dir_all(parent)?;
        }
        let mut to_write = self.clone();
        if to_write.commands.is_empty() {
            to_write.commands = builtin_commands();
        }
        let raw = toml::to_string_pretty(&to_write).context("serialize nick config")?;
        let fname = path
            .file_name()
            .and_then(|n| n.to_str())
            .unwrap_or("config.toml");
        let tmp = path.with_file_name(format!(".{fname}.{}.tmp", std::process::id()));
        {
            let mut file = OpenOptions::new()
                .write(true)
                .create(true)
                .truncate(true)
                .mode(0o644)
                .open(&tmp)?;
            file.write_all(raw.as_bytes())?;
            file.sync_all()?;
        }
        if let Err(err) = fs::rename(&tmp, path) {
            let _ = fs::remove_file(&tmp);
            return Err(err.into());
        }
        Ok(())
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn custom_command_overrides_builtin_and_appends() {
        let mut cfg = AppConfig::default();
        cfg.commands.push(CommandDef {
            id: "test".into(),
            group: "maintenance".into(),
            label: "Fast check".into(),
            cmd: "nix flake check --all-systems".into(),
            mutating: false,
            description: "overridden".into(),
        });
        cfg.commands.push(CommandDef {
            id: "my-cmd".into(),
            group: "custom".into(),
            label: "Custom".into(),
            cmd: "echo hi".into(),
            mutating: false,
            description: "added".into(),
        });
        let merged = cfg.merged_commands();
        assert_eq!(
            merged.iter().find(|c| c.id == "test").unwrap().label,
            "Fast check"
        );
        assert!(merged.iter().any(|c| c.id == "my-cmd"));
    }
}
