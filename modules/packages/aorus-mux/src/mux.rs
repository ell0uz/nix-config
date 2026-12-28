use std::fmt::Write as _;
use std::fs::{self, File, OpenOptions};
use std::io::{self, ErrorKind};
use std::os::fd::AsRawFd;
use std::path::{Path, PathBuf};
use std::process::Command;

use anyhow::{Context, Result, bail};
use serde::Serialize;

use crate::config::AppConfig;

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize)]
#[serde(rename_all = "kebab-case")]
pub enum GpuMode {
    Intel,
    Nvidia,
    HybridActive,
    Unknown,
}

impl GpuMode {
    pub fn as_str(self) -> &'static str {
        match self {
            Self::Intel => "intel",
            Self::Nvidia => "nvidia",
            Self::HybridActive => "hybrid-active",
            Self::Unknown => "unknown",
        }
    }

    pub fn acpi_hex(self) -> Option<&'static str> {
        match self {
            Self::Intel => Some("0x00"),
            Self::Nvidia => Some("0x01"),
            Self::HybridActive | Self::Unknown => None,
        }
    }

    /// Maps runtime/booted GPU state to the MUX target domain for reboot checks.
    pub fn mux_domain(self) -> Option<Self> {
        match self {
            Self::Intel => Some(Self::Intel),
            Self::Nvidia => Some(Self::Nvidia),
            Self::HybridActive => Some(Self::Intel),
            Self::Unknown => None,
        }
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize)]
#[serde(rename_all = "snake_case")]
pub enum CmosStatus {
    Ok,
    Unavailable,
    LockError,
    AcpiError,
}

#[derive(Debug, Clone, Serialize)]
pub struct DrmConnectorInfo {
    pub card: String,
    pub connector: String,
    pub pci_bdf: Option<String>,
    pub vendor: String,
    pub status: String,
    pub enabled: String,
}

#[derive(Debug, Clone, Serialize)]
pub struct GpuDeviceInfo {
    pub pci_bdf: String,
    pub vendor: String,
    pub class: String,
    pub boot_vga: bool,
    pub driver: Option<String>,
    pub runtime_status: Option<String>,
}

#[derive(Debug, Clone, Serialize)]
pub struct BootedGpuReport {
    pub mode: GpuMode,
    pub reason: &'static str,
    pub devices: Vec<GpuDeviceInfo>,
    pub connectors: Vec<DrmConnectorInfo>,
    pub nvidia_runtime_status: Option<String>,
}

#[derive(Debug, Clone, Serialize)]
pub struct MuxState {
    pub acpi_available: bool,
    pub cmos_status: CmosStatus,
    pub cmos_raw: String,
    pub cmos_hex: String,
    pub booted_gpu: GpuMode,
    pub booted_report: BootedGpuReport,
    pub pending_gpu: GpuMode,
    pub pending_label: String,
    pub reboot_required: bool,
}

struct AcpiLock {
    _file: File,
}

impl AcpiLock {
    fn lock_candidates(acpi_path: &str) -> Vec<PathBuf> {
        let mut hash = 0xcbf29ce484222325u64;
        for b in acpi_path.bytes() {
            hash = (hash ^ u64::from(b)).wrapping_mul(0x100000001b3);
        }
        if hash == 0 {
            hash = 1;
        }
        let filename = format!("aorus-mux-{hash:016x}.lock");

        let mut dirs = vec![PathBuf::from("/run/lock")];
        if let Ok(xdg) = std::env::var("XDG_RUNTIME_DIR")
            && !xdg.is_empty()
        {
            dirs.push(PathBuf::from(xdg));
        }
        dirs.push(std::env::temp_dir());

        dirs.into_iter().map(|d| d.join(&filename)).collect()
    }

    fn acquire(acpi_path: &str) -> Result<Self> {
        let mut last_err: Option<io::Error> = None;

        for lock_path in Self::lock_candidates(acpi_path) {
            if let Some(parent) = lock_path.parent() {
                let _ = fs::create_dir_all(parent);
            }

            let file = match OpenOptions::new()
                .create(true)
                .read(true)
                .write(true)
                .truncate(false)
                .open(&lock_path)
            {
                Ok(f) => f,
                Err(e)
                    if matches!(
                        e.kind(),
                        ErrorKind::PermissionDenied | ErrorKind::ReadOnlyFilesystem
                    ) =>
                {
                    last_err = Some(e);
                    continue;
                }
                Err(e) => {
                    return Err(e)
                        .with_context(|| format!("open flock file {}", lock_path.display()));
                }
            };

            loop {
                // SAFETY: `file` is a valid open fd; retry on EINTR for POSIX signal safety.
                let rc = unsafe { libc::flock(file.as_raw_fd(), libc::LOCK_EX) };
                if rc == 0 {
                    return Ok(Self { _file: file });
                }
                let err = io::Error::last_os_error();
                if err.kind() == ErrorKind::Interrupted {
                    continue;
                }
                last_err = Some(err);
                break;
            }
        }

        Err(last_err.unwrap_or_else(|| io::Error::other("unable to acquire ACPI lock")))
            .context("flock acquire failed across candidate lock directories")
    }
}

impl Drop for AcpiLock {
    fn drop(&mut self) {
        // SAFETY: Closing `_file` releases the flock; explicit unlock is safe on valid fd.
        unsafe {
            let _ = libc::flock(self._file.as_raw_fd(), libc::LOCK_UN);
        }
    }
}

fn read_trimmed(path: impl AsRef<Path>) -> Option<String> {
    fs::read_to_string(path)
        .ok()
        .map(|s| s.trim().to_string())
        .filter(|s| !s.is_empty())
}

fn symlink_basename(path: impl AsRef<Path>) -> Option<String> {
    fs::read_link(path)
        .ok()
        .and_then(|p| p.file_name().map(|n| n.to_string_lossy().into_owned()))
}

fn parse_cmos_byte(raw: &str) -> Option<u8> {
    let trimmed = raw.trim().trim_matches('\0');
    if trimmed.is_empty() {
        return None;
    }

    // Support responses like "0x0", "0x01", "0x00000000", or "AE_OK: 0x1".
    let token = trimmed
        .split(|c: char| c.is_whitespace() || c == ',')
        .rfind(|t| !t.is_empty())?
        .to_ascii_lowercase();

    let lower_all = trimmed.to_ascii_lowercase();
    if lower_all.contains("error") || lower_all.contains("ae_not_") || lower_all.contains("failed")
    {
        return None;
    }

    let hex = token.strip_prefix("0x").unwrap_or(&token);
    if hex.is_empty() || hex.len() > 8 || !hex.chars().all(|c| c.is_ascii_hexdigit()) {
        return None;
    }

    let val = u32::from_str_radix(hex, 16).ok()?;
    u8::try_from(val).ok()
}

pub fn ensure_driver(cfg: &AppConfig) -> Result<()> {
    let _lock = AcpiLock::acquire(&cfg.mux.acpi_call_path)?;
    let path = Path::new(&cfg.mux.acpi_call_path);
    if path.exists() {
        return Ok(());
    }
    let status = Command::new("modprobe")
        .arg("acpi_call")
        .status()
        .context("failed to execute modprobe acpi_call")?;
    if !status.success() {
        bail!("modprobe acpi_call exited with {status}");
    }
    if !path.exists() {
        bail!(
            "{} is not available after modprobe. Enable 'hardware.aorus-mux.enable = true;' in your NixOS config.",
            cfg.mux.acpi_call_path
        );
    }
    Ok(())
}

pub fn read_cmos_state(cfg: &AppConfig) -> (CmosStatus, String, String) {
    let path = Path::new(&cfg.mux.acpi_call_path);
    if !path.exists() {
        return (CmosStatus::Unavailable, String::new(), String::new());
    }

    let Ok(_lock) = AcpiLock::acquire(&cfg.mux.acpi_call_path) else {
        return (CmosStatus::LockError, String::new(), String::new());
    };

    let cmd = format!("{}\n", cfg.mux.read_cmd);
    if let Err(err) = fs::write(path, cmd) {
        return (CmosStatus::AcpiError, err.to_string(), String::new());
    }

    let raw = match fs::read_to_string(path) {
        Ok(s) => s.replace('\0', "").trim().to_string(),
        Err(err) => return (CmosStatus::AcpiError, err.to_string(), String::new()),
    };

    if let Some(byte) = parse_cmos_byte(&raw) {
        let normalized = format!("0x{byte:x}");
        (CmosStatus::Ok, raw, normalized)
    } else {
        (CmosStatus::AcpiError, raw, String::new())
    }
}

pub fn read_cmos_hex(cfg: &AppConfig) -> String {
    read_cmos_state(cfg).2
}

fn collect_pci_gpus() -> Vec<GpuDeviceInfo> {
    let mut devices = Vec::new();
    let Ok(entries) = fs::read_dir("/sys/bus/pci/devices") else {
        return devices;
    };

    for entry in entries.flatten() {
        let path = entry.path();
        let Some(class) = read_trimmed(path.join("class")) else {
            continue;
        };
        let cls = class.trim_start_matches("0x").to_ascii_lowercase();
        if !cls.starts_with("0300") && !cls.starts_with("0302") && !cls.starts_with("0380") {
            continue;
        }

        let bdf = entry.file_name().to_string_lossy().into_owned();
        let vendor = read_trimmed(path.join("vendor"))
            .unwrap_or_default()
            .to_ascii_lowercase();
        let boot_vga = read_trimmed(path.join("boot_vga")).as_deref() == Some("1");
        let driver = symlink_basename(path.join("driver"));
        let runtime_status = read_trimmed(path.join("power/runtime_status"));

        devices.push(GpuDeviceInfo {
            pci_bdf: bdf,
            vendor,
            class,
            boot_vga,
            driver,
            runtime_status,
        });
    }

    devices.sort_by(|a, b| a.pci_bdf.cmp(&b.pci_bdf));
    devices
}

fn collect_drm_connectors(devices: &[GpuDeviceInfo]) -> Vec<DrmConnectorInfo> {
    let mut connectors = Vec::new();
    let Ok(entries) = fs::read_dir("/sys/class/drm") else {
        return connectors;
    };

    for entry in entries.flatten() {
        let name = entry.file_name().to_string_lossy().into_owned();
        let Some((card, connector)) = name.split_once('-') else {
            continue;
        };
        if !card.starts_with("card") || connector.is_empty() {
            continue;
        }

        let path = entry.path();
        let status = read_trimmed(path.join("status")).unwrap_or_else(|| "unknown".into());
        let enabled = read_trimmed(path.join("enabled")).unwrap_or_else(|| "unknown".into());

        let card_dev_link: PathBuf = Path::new("/sys/class/drm").join(card).join("device");
        let pci_bdf = symlink_basename(&card_dev_link);

        let vendor = pci_bdf
            .as_deref()
            .and_then(|bdf| devices.iter().find(|d| d.pci_bdf == bdf))
            .map(|d| d.vendor.clone())
            .or_else(|| read_trimmed(card_dev_link.join("vendor")).map(|v| v.to_ascii_lowercase()))
            .unwrap_or_default();

        connectors.push(DrmConnectorInfo {
            card: card.to_string(),
            connector: connector.to_string(),
            pci_bdf,
            vendor,
            status,
            enabled,
        });
    }

    connectors.sort_by(|a, b| (&a.card, &a.connector).cmp(&(&b.card, &b.connector)));
    connectors
}

fn summarize_nvidia_runtime_status(devices: &[GpuDeviceInfo]) -> Option<String> {
    let statuses: Vec<&str> = devices
        .iter()
        .filter(|d| d.vendor == "0x10de")
        .filter_map(|d| d.runtime_status.as_deref())
        .collect();
    if statuses.is_empty() {
        return None;
    }
    if statuses.contains(&"active") {
        Some("active".to_string())
    } else {
        Some(statuses[0].to_string())
    }
}

pub fn detect_booted_gpu_report() -> BootedGpuReport {
    let devices = collect_pci_gpus();
    let connectors = collect_drm_connectors(&devices);
    let nvidia_runtime_status = summarize_nvidia_runtime_status(&devices);

    let active_connectors: Vec<&DrmConnectorInfo> = connectors
        .iter()
        .filter(|c| c.status == "connected" || c.enabled == "enabled")
        .collect();

    let intel_active = active_connectors.iter().any(|c| c.vendor == "0x8086");
    let nvidia_active = active_connectors.iter().any(|c| c.vendor == "0x10de");

    let (mode, reason) = if nvidia_active && intel_active {
        (GpuMode::HybridActive, "drm_intel_and_nvidia_active")
    } else if nvidia_active {
        (GpuMode::Nvidia, "drm_nvidia_active")
    } else if intel_active {
        (GpuMode::Intel, "drm_intel_active")
    } else if let Some(vga_dev) = devices.iter().find(|d| d.boot_vga) {
        let mode = match vga_dev.vendor.as_str() {
            "0x10de" => GpuMode::Nvidia,
            "0x8086" => GpuMode::Intel,
            _ => GpuMode::Unknown,
        };
        (mode, "pci_boot_vga_fallback")
    } else if devices.iter().any(|d| d.vendor == "0x10de") {
        (GpuMode::Nvidia, "pci_nvidia_present_fallback")
    } else if devices.iter().any(|d| d.vendor == "0x8086") {
        (GpuMode::Intel, "pci_intel_present_fallback")
    } else {
        (GpuMode::Unknown, "no_gpu_detected")
    };

    BootedGpuReport {
        mode,
        reason,
        devices,
        connectors,
        nvidia_runtime_status,
    }
}

pub fn detect_booted_gpu() -> GpuMode {
    detect_booted_gpu_report().mode
}

impl BootedGpuReport {
    pub fn summary_line(&self) -> String {
        let mode_label = match self.mode {
            GpuMode::Intel => "intel (MSHybrid)",
            GpuMode::Nvidia => "nvidia (dGPU-only)",
            GpuMode::HybridActive => "hybrid-active",
            GpuMode::Unknown => "unknown",
        };

        let active_outputs: Vec<String> = self
            .connectors
            .iter()
            .filter(|c| c.status == "connected" || c.enabled == "enabled")
            .map(|c| {
                let tag = match c.vendor.as_str() {
                    "0x8086" => "iGPU",
                    "0x10de" => "dGPU",
                    other => other,
                };
                format!("{}:{}", c.connector, tag)
            })
            .collect();

        let outputs_str = if active_outputs.is_empty() {
            "none".to_string()
        } else {
            active_outputs.join(",")
        };

        let pm = self.nvidia_runtime_status.as_deref().unwrap_or("n/a");

        format!(
            "gpu: {mode_label} · out [{outputs_str}] · nv_pm {pm} · via {}",
            self.reason
        )
    }

    pub fn debug_dump(&self) -> String {
        let mut out = String::new();
        let _ = writeln!(out, "GPU Detection Debug");
        let _ = writeln!(out, "  mode    : {:?}", self.mode);
        let _ = writeln!(out, "  reason  : {}", self.reason);
        let _ = writeln!(
            out,
            "  nv_pm   : {}",
            self.nvidia_runtime_status.as_deref().unwrap_or("n/a")
        );

        let _ = writeln!(out, "  PCI devices ({}):", self.devices.len());
        for dev in &self.devices {
            let driver = dev.driver.as_deref().unwrap_or("unbound");
            let pm = dev.runtime_status.as_deref().unwrap_or("n/a");
            let vga = if dev.boot_vga { " boot_vga" } else { "" };
            let _ = writeln!(
                out,
                "    {}  vendor={}  class={}  drv={}  pm={}{}",
                dev.pci_bdf, dev.vendor, dev.class, driver, pm, vga
            );
        }

        let _ = writeln!(out, "  DRM connectors ({}):", self.connectors.len());
        for conn in &self.connectors {
            let bdf = conn.pci_bdf.as_deref().unwrap_or("?");
            let _ = writeln!(
                out,
                "    {}-{}  bdf={}  vendor={}  status={}  enabled={}",
                conn.card, conn.connector, bdf, conn.vendor, conn.status, conn.enabled
            );
        }

        out
    }
}

pub fn collect_state(cfg: &AppConfig) -> MuxState {
    let acpi_available = Path::new(&cfg.mux.acpi_call_path).exists();
    let (cmos_status, cmos_raw, cmos_hex) = read_cmos_state(cfg);
    let booted_report = detect_booted_gpu_report();
    let booted_gpu = booted_report.mode;

    let (pending_gpu, pending_label) = match cmos_status {
        CmosStatus::Ok => match cmos_hex.as_str() {
            "0x0" => (GpuMode::Intel, cfg.labels.intel.clone()),
            "0x1" => (GpuMode::Nvidia, cfg.labels.nvidia.clone()),
            other => (GpuMode::Unknown, format!("Unknown ({other})")),
        },
        CmosStatus::Unavailable => (GpuMode::Unknown, "Unknown (unavailable)".to_string()),
        CmosStatus::LockError => (GpuMode::Unknown, "Unknown (lock error)".to_string()),
        CmosStatus::AcpiError => {
            let detail = if cmos_raw.is_empty() {
                "acpi error".to_string()
            } else {
                cmos_raw.clone()
            };
            (GpuMode::Unknown, format!("Unknown ({detail})"))
        }
    };

    let reboot_required = match (booted_gpu.mux_domain(), pending_gpu.mux_domain()) {
        (Some(boot_dom), Some(pending_dom)) => boot_dom != pending_dom,
        _ => false,
    };

    MuxState {
        acpi_available,
        cmos_status,
        cmos_raw,
        cmos_hex,
        booted_gpu,
        booted_report,
        pending_gpu,
        pending_label,
        reboot_required,
    }
}

pub fn write_mux_mode(cfg: &AppConfig, target: GpuMode) -> Result<()> {
    let hex = target
        .acpi_hex()
        .with_context(|| format!("unsupported GPU MUX target: {}", target.as_str()))?;
    ensure_driver(cfg)?;
    let _lock = AcpiLock::acquire(&cfg.mux.acpi_call_path)?;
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
