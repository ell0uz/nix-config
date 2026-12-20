use std::fs;
use std::path::Path;
use std::process::Command;

#[derive(Debug, Clone)]
pub struct HostSummary {
    pub name: String,
    pub system: String,
    pub flags: Vec<&'static str>,
}

#[derive(Debug, Clone)]
pub struct DoctorCheck {
    pub name: String,
    pub status: &'static str, // "ok" | "warn" | "miss"
    pub detail: String,
}

pub fn discover_hosts() -> Vec<HostSummary> {
    let path = Path::new("modules/hosts.nix");
    let Ok(src) = fs::read_to_string(path) else {
        return vec![HostSummary {
            name: "umbreon".into(),
            system: "x86_64-linux".into(),
            flags: vec!["intel", "nvidia", "impermanence"],
        }];
    };

    let mut hosts = Vec::new();
    let mut current: Option<(String, String, Vec<&'static str>)> = None;
    for line in src.lines() {
        let trimmed = line.trim();
        if trimmed.starts_with('#') {
            continue;
        }
        if let Some((name, _)) = trimmed.split_once("= mkHost") {
            if let Some((n, s, f)) = current.take() {
                hosts.push(HostSummary {
                    name: n,
                    system: s,
                    flags: f,
                });
            }
            current = Some((name.trim().to_string(), "x86_64-linux".into(), Vec::new()));
            continue;
        }
        if let Some((_, ref mut sys, ref mut flags)) = current {
            if trimmed.starts_with("system =")
                && let Some(val) = trimmed.split('"').nth(1)
            {
                *sys = val.to_string();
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
        }
    }
    if let Some((n, s, f)) = current {
        hosts.push(HostSummary {
            name: n,
            system: s,
            flags: f,
        });
    }
    hosts
}

pub fn run_doctor() -> Vec<DoctorCheck> {
    let tools = ["nix", "just", "git", "jj"];
    let mut checks: Vec<DoctorCheck> = tools
        .into_iter()
        .map(|bin| {
            let found = Command::new("which")
                .arg(bin)
                .output()
                .map(|o| o.status.success())
                .unwrap_or(false);
            DoctorCheck {
                name: format!("tool:{bin}"),
                status: if found { "ok" } else { "miss" },
                detail: if found {
                    "available in PATH".into()
                } else {
                    "not found".into()
                },
            }
        })
        .collect();

    for (label, rel) in [
        ("flake.nix", "flake.nix"),
        (".tack/pins.toml", ".tack/pins.toml"),
        ("modules/hosts.nix", "modules/hosts.nix"),
        ("aorus-fan crate", "modules/packages/aorus-fan/Cargo.toml"),
        ("aorus-mux crate", "modules/packages/aorus-mux/Cargo.toml"),
        ("nick crate", "modules/packages/nick/Cargo.toml"),
    ] {
        let ok = Path::new(rel).is_file();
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
    Command::new("which")
        .arg("nix")
        .output()
        .map(|o| o.status.success())
        .unwrap_or(false)
}
