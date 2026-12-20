use std::fs::{self, OpenOptions};
use std::io::Write;
use std::os::unix::fs::OpenOptionsExt;
use std::path::{Path, PathBuf};

use anyhow::{Context, Result, bail};
use serde::{Deserialize, Serialize};

use crate::theme::ThemeConfig;

pub const ETC_CONFIG_PATH: &str = "/etc/aorus-mux/config.toml";

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize, Default)]
#[serde(rename_all = "lowercase")]
pub enum RebootPolicy {
    #[default]
    Prompt,
    Auto,
    Never,
}

impl RebootPolicy {
    pub fn next(self) -> Self {
        match self {
            Self::Prompt => Self::Auto,
            Self::Auto => Self::Never,
            Self::Never => Self::Prompt,
        }
    }

    pub fn label(self) -> &'static str {
        match self {
            Self::Prompt => "prompt",
            Self::Auto => "auto",
            Self::Never => "never",
        }
    }
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct MuxSettings {
    #[serde(default)]
    pub reboot_policy: RebootPolicy,
    #[serde(default = "default_true")]
    pub confirm_switch: bool,
    #[serde(default = "default_acpi_call")]
    pub acpi_call_path: String,
    #[serde(default = "default_read_cmd")]
    pub read_cmd: String,
    #[serde(default = "default_write_prefix")]
    pub write_prefix: String,
}

fn default_true() -> bool {
    true
}
fn default_acpi_call() -> String {
    "/proc/acpi/call".into()
}
fn default_read_cmd() -> String {
    "\\_SB.PCI0.AMW0.WMBC 0x00 0xE6 0x00".into()
}
fn default_write_prefix() -> String {
    "\\_SB.PCI0.AMW0.WMBD 0x00 0xE6".into()
}

impl Default for MuxSettings {
    fn default() -> Self {
        Self {
            reboot_policy: RebootPolicy::Prompt,
            confirm_switch: true,
            acpi_call_path: default_acpi_call(),
            read_cmd: default_read_cmd(),
            write_prefix: default_write_prefix(),
        }
    }
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ModeLabels {
    #[serde(default = "default_intel_label")]
    pub intel: String,
    #[serde(default = "default_nvidia_label")]
    pub nvidia: String,
}

fn default_intel_label() -> String {
    "Intel Graphics (MSHybrid)".into()
}
fn default_nvidia_label() -> String {
    "NVIDIA Graphics (dGPU-only)".into()
}

impl Default for ModeLabels {
    fn default() -> Self {
        Self {
            intel: default_intel_label(),
            nvidia: default_nvidia_label(),
        }
    }
}

#[derive(Debug, Clone, Serialize, Deserialize, Default)]
pub struct AppConfig {
    #[serde(default)]
    pub theme: ThemeConfig,
    #[serde(default)]
    pub mux: MuxSettings,
    #[serde(default)]
    pub labels: ModeLabels,
}

impl AppConfig {
    pub fn resolve_path(explicit: Option<&Path>) -> PathBuf {
        if let Some(p) = explicit {
            return p.to_path_buf();
        }
        let etc = PathBuf::from(ETC_CONFIG_PATH);
        if etc.is_file() {
            return etc;
        }
        if let Some(dir) = dirs::config_dir() {
            return dir.join("aorus-mux").join("config.toml");
        }
        etc
    }

    pub fn load(explicit: Option<&Path>) -> (Self, PathBuf) {
        let path = Self::resolve_path(explicit);
        let cfg = fs::read_to_string(&path)
            .ok()
            .and_then(|raw| toml::from_str::<Self>(&raw).ok())
            .unwrap_or_default();
        (cfg, path)
    }

    pub fn save_atomic(&self, path: &Path) -> Result<()> {
        if let Ok(meta) = fs::symlink_metadata(path)
            && meta.file_type().is_symlink()
        {
            bail!("refusing to write through symlink: {}", path.display());
        }
        if let Some(parent) = path.parent() {
            fs::create_dir_all(parent)?;
        }
        let raw = toml::to_string_pretty(self).context("serialize aorus-mux config")?;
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
