use std::fs;
use std::path::Path;
use std::process::Command;

#[derive(Debug, Clone)]
pub struct HostSummary {
    pub name: String,
    pub system: String,
    pub state_version: String,
    pub flags: Vec<&'static str>,
}

#[derive(Debug, Clone)]
pub struct DoctorCheck {
    pub name: String,
    pub status: &'static str, // "ok" | "warn" | "miss"
    pub detail: String,
}

pub fn bin_available(bin: &str) -> bool {
    let exe = bin.split_whitespace().next().unwrap_or(bin);
    Command::new("which")
        .arg(exe)
        .output()
        .map(|o| o.status.success())
        .unwrap_or(false)
}

pub fn discover_hosts(root: &Path) -> Vec<HostSummary> {
    let path = root.join("modules/flake/hosts.nix");
    let Ok(src) = fs::read_to_string(path) else {
        return vec![
            HostSummary {
                name: "umbreon".into(),
                system: "x86_64-linux".into(),
                state_version: "26.11".into(),
                flags: vec!["intel", "nvidia", "impermanence", "luks-keyring"],
            },
            HostSummary {
                name: "winpooter".into(),
                system: "x86_64-linux".into(),
                state_version: "26.05".into(),
                flags: vec!["wsl"],
            },
        ];
    };

    let mut hosts = Vec::new();
    let mut current: Option<(String, String, String, Vec<&'static str>)> = None;
    for line in src.lines() {
        let trimmed = line.trim();
        if trimmed.starts_with('#') {
            continue;
        }
        if let Some((name, _)) = trimmed.split_once("= mkHost") {
            if let Some((n, s, sv, f)) = current.take() {
                hosts.push(HostSummary {
                    name: n,
                    system: s,
                    state_version: sv,
                    flags: f,
                });
            }
            current = Some((
                name.trim().to_string(),
                "x86_64-linux".into(),
                String::new(),
                Vec::new(),
            ));
            continue;
        }
        if let Some((_, ref mut sys, ref mut state_version, ref mut flags)) = current {
            if trimmed.starts_with("system =")
                && let Some(val) = trimmed.split('"').nth(1)
            {
                *sys = val.to_string();
            }
            if trimmed.starts_with("stateVersion =")
                && let Some(val) = trimmed.split('"').nth(1)
            {
                *state_version = val.to_string();
            }
            if trimmed.contains("hasIntel = true") {
                flags.push("intel");
            }
            if trimmed.contains("hasNvidia = true") {
                flags.push("nvidia");
            }
            if trimmed.contains("isWSL = true") {
                flags.push("wsl");
            }
            if trimmed.contains("hasImpermanence = true") {
                flags.push("impermanence");
            }
            if trimmed.contains("keyring.inheritLuksKey = true") {
                flags.push("luks-keyring");
            }
        }
    }
    if let Some((n, s, sv, f)) = current {
        hosts.push(HostSummary {
            name: n,
            system: s,
            state_version: sv,
            flags: f,
        });
    }
    hosts
}

#[derive(Debug, Clone)]
pub struct SpecialisationSummary {
    pub name: String,
    pub source: String,
    pub built: bool,
}

/// Discovers NixOS specialisations from repo modules and live built system profile.
pub fn discover_specialisations(root: &Path) -> Vec<SpecialisationSummary> {
    let mut specs = vec![SpecialisationSummary {
        name: "default".into(),
        source: "base host configuration".into(),
        built: Path::new("/nix/var/nix/profiles/system").exists(),
    }];

    let mut seen: Vec<String> = vec!["default".into()];

    let spec_file = root.join("modules/features/theme/specialisations.nix");
    if let Ok(src) = fs::read_to_string(&spec_file) {
        for line in src.lines() {
            let trimmed = line.trim();
            if trimmed.starts_with('#') {
                continue;
            }
            if let Some((lhs, _)) = trimmed.split_once(".configuration") {
                let name = lhs.trim();
                if !name.is_empty()
                    && name
                        .chars()
                        .all(|c| c.is_ascii_alphanumeric() || c == '-' || c == '_')
                    && !seen.iter().any(|s| s == name)
                {
                    let built = Path::new("/nix/var/nix/profiles/system/specialisation")
                        .join(name)
                        .exists();
                    seen.push(name.to_string());
                    specs.push(SpecialisationSummary {
                        name: name.to_string(),
                        source: "modules/features/theme/specialisations.nix".into(),
                        built,
                    });
                }
            }
        }
    }

    if let Ok(entries) = fs::read_dir("/nix/var/nix/profiles/system/specialisation") {
        let mut live: Vec<String> = entries
            .flatten()
            .filter_map(|e| e.file_name().into_string().ok())
            .filter(|n| !seen.iter().any(|s| s == n))
            .collect();
        live.sort();
        for name in live {
            seen.push(name.clone());
            specs.push(SpecialisationSummary {
                name,
                source: "/nix/var/nix/profiles/system/specialisation".into(),
                built: true,
            });
        }
    }

    specs
}

pub fn run_doctor(root: &Path) -> Vec<DoctorCheck> {
    let mut checks = vec![DoctorCheck {
        name: "repo_root".into(),
        status: if root.is_dir() { "ok" } else { "miss" },
        detail: root.display().to_string(),
    }];

    for (bin, optional, hint) in [
        ("nix", false, "not found"),
        ("just", false, "not found"),
        ("tack", true, "optional (pin manager)"),
        ("nh", true, "optional (rebuild helper)"),
        ("git", false, "not found"),
        ("jj", true, "optional (jujutsu VCS)"),
        ("leaf", true, "optional (markdown reader)"),
    ] {
        let found = bin_available(bin);
        checks.push(DoctorCheck {
            name: format!("tool:{bin}"),
            status: if found {
                "ok"
            } else if optional {
                "warn"
            } else {
                "miss"
            },
            detail: if found {
                "available in PATH".into()
            } else {
                hint.into()
            },
        });
    }

    for (label, rel) in [
        ("flake.nix", "flake.nix"),
        ("justfile", "justfile"),
        (".tack/pins.toml", ".tack/pins.toml"),
        (".tack/pins.lock.json", ".tack/pins.lock.json"),
        ("modules/flake/hosts.nix", "modules/flake/hosts.nix"),
        (
            "specialisations",
            "modules/features/theme/specialisations.nix",
        ),
        ("aorus-fan crate", "modules/packages/aorus-fan/Cargo.toml"),
        ("aorus-mux crate", "modules/packages/aorus-mux/Cargo.toml"),
        ("nick crate", "modules/packages/nick/Cargo.toml"),
    ] {
        let ok = root.join(rel).is_file();
        checks.push(DoctorCheck {
            name: label.into(),
            status: if ok { "ok" } else { "warn" },
            detail: if ok {
                rel.into()
            } else {
                format!("missing {rel}")
            },
        });
    }
    checks
}

pub fn nix_available() -> bool {
    bin_available("nix")
}
