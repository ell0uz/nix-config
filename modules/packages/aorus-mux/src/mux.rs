use std::fs;
use std::path::Path;
use std::process::Command;

use anyhow::{Context, Result, bail};
use serde::Serialize;

use crate::config::AppConfig;

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize)]
#[serde(rename_all = "lowercase")]
pub enum GpuMode {
    Intel,
    Nvidia,
    Unknown,
}

impl GpuMode {
    pub fn as_str(self) -> &'static str {
        match self {
            Self::Intel => "intel",
            Self::Nvidia => "nvidia",
            Self::Unknown => "unknown",
        }
    }

    pub fn acpi_hex(self) -> Option<&'static str> {
        match self {
            Self::Intel => Some("0x00"),
            Self::Nvidia => Some("0x01"),
            Self::Unknown => None,
        }
    }
}

#[derive(Debug, Clone, Serialize)]
pub struct MuxState {
    pub acpi_available: bool,
    pub booted_gpu: GpuMode,
    pub cmos_hex: String,
    pub pending_gpu: GpuMode,
    pub pending_label: String,
    pub reboot_required: bool,
}

pub fn ensure_driver(cfg: &AppConfig) -> Result<()> {
    let path = Path::new(&cfg.mux.acpi_call_path);
    if path.exists() {
        return Ok(());
    }
    let _ = Command::new("modprobe").arg("acpi_call").status();
    if !path.exists() {
        bail!(
            "{} is not available. Enable 'hardware.aorus-mux.enable = true;' in your NixOS config.",
            cfg.mux.acpi_call_path
        );
    }
    Ok(())
}

pub fn read_cmos_hex(cfg: &AppConfig) -> String {
    let path = Path::new(&cfg.mux.acpi_call_path);
    if !path.exists() {
        return String::new();
    }
    if fs::write(path, format!("{}\n", cfg.mux.read_cmd)).is_err() {
        return String::new();
    }
    fs::read_to_string(path)
        .unwrap_or_default()
        .replace(['\0', '\n', ' '], "")
        .trim()
        .to_string()
}

pub fn detect_booted_gpu() -> GpuMode {
    let Ok(out) = Command::new("lspci").args(["-nn"]).output() else {
        return GpuMode::Unknown;
    };
    if !out.status.success() {
        return GpuMode::Unknown;
    }

    let stdout = String::from_utf8_lossy(&out.stdout);
    let mut has_nvidia = false;
    let mut has_intel = false;

    for line in stdout.lines() {
        let is_gpu = line.contains("VGA compatible controller")
            || line.contains("3D controller")
            || line.contains("Display controller");
        if !is_gpu {
            continue;
        }
        if line.contains("[10de:") {
            has_nvidia = true;
        }
        if line.contains("[8086:") {
            has_intel = true;
        }
    }

    // On this output, only [10de:...] at 01:00.0 is a GPU, so this returns GpuMode::Nvidia.
    if has_nvidia {
        GpuMode::Nvidia
    } else if has_intel {
        GpuMode::Intel
    } else {
        GpuMode::Unknown
    }
}

pub fn collect_state(cfg: &AppConfig) -> MuxState {
    let acpi_available = Path::new(&cfg.mux.acpi_call_path).exists();
    let cmos_hex = read_cmos_hex(cfg);
    let booted_gpu = detect_booted_gpu();
    let (pending_gpu, pending_label) = match cmos_hex.as_str() {
        "0x0" => (GpuMode::Intel, cfg.labels.intel.clone()),
        "0x1" => (GpuMode::Nvidia, cfg.labels.nvidia.clone()),
        other => (
            GpuMode::Unknown,
            format!(
                "Unknown ({})",
                if other.is_empty() {
                    "unavailable"
                } else {
                    other
                }
            ),
        ),
    };
    let reboot_required = booted_gpu != GpuMode::Unknown
        && pending_gpu != GpuMode::Unknown
        && booted_gpu != pending_gpu;

    MuxState {
        acpi_available,
        booted_gpu,
        cmos_hex,
        pending_gpu,
        pending_label,
        reboot_required,
    }
}

pub fn write_mux_mode(cfg: &AppConfig, target: GpuMode) -> Result<()> {
    let hex = target.acpi_hex().context("unsupported GPU target")?;
    ensure_driver(cfg)?;
    let cmd = format!("{} {hex}\n", cfg.mux.write_prefix);
    fs::write(&cfg.mux.acpi_call_path, cmd)
        .with_context(|| format!("write MUX switch to {}", cfg.mux.acpi_call_path))
}

pub fn reboot_now() -> Result<()> {
    let status = Command::new("systemctl").arg("reboot").status()?;
    if !status.success() {
        bail!("systemctl reboot exited with {status}");
    }
    Ok(())
}
