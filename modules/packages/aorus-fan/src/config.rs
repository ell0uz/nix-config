use std::fs::{self, OpenOptions};
use std::io::Write;
use std::os::unix::fs::OpenOptionsExt;
use std::path::{Path, PathBuf};

use anyhow::{Context, Result, bail};
use serde::{Deserialize, Serialize};

use crate::theme::ThemeConfig;

pub const ETC_CONFIG_PATH: &str = "/etc/aorus-fan/config.toml";
pub const PREV_STATE_PATH: &str = "/run/aorus-fan/prev-state.toml";

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct MonitorConfig {
    #[serde(default = "default_poll_ms")]
    pub poll_ms: u64,
    #[serde(default = "default_history_points")]
    pub history_points: usize,
    #[serde(default = "default_view")]
    pub default_view: String,
}

fn default_poll_ms() -> u64 {
    1000
}
fn default_history_points() -> usize {
    90
}
fn default_view() -> String {
    "monitor".to_string()
}

impl Default for MonitorConfig {
    fn default() -> Self {
        Self {
            poll_ms: default_poll_ms(),
            history_points: default_history_points(),
            default_view: default_view(),
        }
    }
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ThresholdsConfig {
    #[serde(default = "default_cpu_warn")]
    pub cpu_warn_c: f64,
    #[serde(default = "default_cpu_hot")]
    pub cpu_hot_c: f64,
    #[serde(default = "default_gpu_warn")]
    pub gpu_warn_c: f64,
    #[serde(default = "default_gpu_hot")]
    pub gpu_hot_c: f64,
    #[serde(default = "default_pch_warn")]
    pub pch_warn_c: f64,
    #[serde(default = "default_pch_hot")]
    pub pch_hot_c: f64,
    #[serde(default = "default_ssd_warn")]
    pub ssd_warn_c: f64,
    #[serde(default = "default_ssd_hot")]
    pub ssd_hot_c: f64,
}

fn default_cpu_warn() -> f64 {
    75.0
}
fn default_cpu_hot() -> f64 {
    88.0
}
fn default_gpu_warn() -> f64 {
    72.0
}
fn default_gpu_hot() -> f64 {
    84.0
}
fn default_pch_warn() -> f64 {
    68.0
}
fn default_pch_hot() -> f64 {
    78.0
}
fn default_ssd_warn() -> f64 {
    60.0
}
fn default_ssd_hot() -> f64 {
    70.0
}

impl Default for ThresholdsConfig {
    fn default() -> Self {
        Self {
            cpu_warn_c: default_cpu_warn(),
            cpu_hot_c: default_cpu_hot(),
            gpu_warn_c: default_gpu_warn(),
            gpu_hot_c: default_gpu_hot(),
            pch_warn_c: default_pch_warn(),
            pch_hot_c: default_pch_hot(),
            ssd_warn_c: default_ssd_warn(),
            ssd_hot_c: default_ssd_hot(),
        }
    }
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct HotkeyConfig {
    #[serde(default = "default_hotkey_mode")]
    pub mode: u8,
    #[serde(default = "default_hotkey_speed")]
    pub custom_speed: u8,
    #[serde(default = "default_true")]
    pub quiet_thermal_target: bool,
}

fn default_hotkey_mode() -> u8 {
    5
}
fn default_hotkey_speed() -> u8 {
    229
}
fn default_true() -> bool {
    true
}

impl Default for HotkeyConfig {
    fn default() -> Self {
        Self {
            mode: default_hotkey_mode(),
            custom_speed: default_hotkey_speed(),
            quiet_thermal_target: true,
        }
    }
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct BatteryConfig {
    #[serde(default = "default_charge_limit")]
    pub charge_limit: u8,
    #[serde(default = "default_true")]
    pub custom_mode: bool,
}

fn default_charge_limit() -> u8 {
    80
}

impl Default for BatteryConfig {
    fn default() -> Self {
        Self {
            charge_limit: default_charge_limit(),
            custom_mode: true,
        }
    }
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct CurvePreset {
    pub name: String,
    /// Exactly 15 points: [temp_c, speed_0_to_255]
    pub points: Vec<[u8; 2]>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct AppConfig {
    #[serde(default)]
    pub theme: ThemeConfig,
    #[serde(default)]
    pub monitor: MonitorConfig,
    #[serde(default)]
    pub thresholds: ThresholdsConfig,
    #[serde(default)]
    pub hotkey: HotkeyConfig,
    #[serde(default)]
    pub battery: BatteryConfig,
    #[serde(default = "default_curves")]
    pub curves: Vec<CurvePreset>,
}

pub fn default_curves() -> Vec<CurvePreset> {
    vec![
        CurvePreset {
            name: "silent".into(),
            points: vec![
                [35, 0],
                [42, 20],
                [48, 36],
                [54, 52],
                [58, 68],
                [62, 84],
                [66, 102],
                [70, 120],
                [74, 140],
                [78, 162],
                [82, 184],
                [86, 206],
                [90, 224],
                [94, 240],
                [98, 255],
            ],
        },
        CurvePreset {
            name: "balanced".into(),
            points: vec![
                [30, 18],
                [38, 34],
                [44, 50],
                [50, 68],
                [55, 86],
                [60, 108],
                [64, 128],
                [68, 148],
                [72, 168],
                [76, 188],
                [80, 206],
                [84, 222],
                [88, 236],
                [92, 248],
                [96, 255],
            ],
        },
        CurvePreset {
            name: "performance".into(),
            points: vec![
                [30, 48],
                [36, 72],
                [42, 96],
                [48, 118],
                [54, 142],
                [60, 166],
                [65, 188],
                [70, 208],
                [75, 224],
                [80, 236],
                [84, 244],
                [88, 250],
                [92, 255],
                [95, 255],
                [98, 255],
            ],
        },
    ]
}

impl Default for AppConfig {
    fn default() -> Self {
        Self {
            theme: ThemeConfig::default(),
            monitor: MonitorConfig::default(),
            thresholds: ThresholdsConfig::default(),
            hotkey: HotkeyConfig::default(),
            battery: BatteryConfig::default(),
            curves: default_curves(),
        }
    }
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct SavedState {
    pub prev_mode: u8,
    pub prev_custom_speed: u8,
    pub prev_thermal_target: u8,
}

impl AppConfig {
    pub fn validate(&mut self) {
        self.monitor.poll_ms = self.monitor.poll_ms.clamp(250, 10_000);
        self.monitor.history_points = self.monitor.history_points.clamp(20, 600);
        self.hotkey.mode = self.hotkey.mode.min(5);
        self.hotkey.custom_speed = self.hotkey.custom_speed.min(229);
        self.battery.charge_limit = self.battery.charge_limit.clamp(50, 100);
        self.thresholds.cpu_warn_c = self.thresholds.cpu_warn_c.clamp(40.0, 100.0);
        self.thresholds.cpu_hot_c = self
            .thresholds
            .cpu_hot_c
            .max(self.thresholds.cpu_warn_c + 2.0)
            .min(105.0);
        self.thresholds.gpu_warn_c = self.thresholds.gpu_warn_c.clamp(40.0, 95.0);
        self.thresholds.gpu_hot_c = self
            .thresholds
            .gpu_hot_c
            .max(self.thresholds.gpu_warn_c + 2.0)
            .min(100.0);
        self.thresholds.pch_warn_c = self.thresholds.pch_warn_c.clamp(40.0, 95.0);
        self.thresholds.pch_hot_c = self
            .thresholds
            .pch_hot_c
            .max(self.thresholds.pch_warn_c + 2.0)
            .min(105.0);
        self.thresholds.ssd_warn_c = self.thresholds.ssd_warn_c.clamp(35.0, 85.0);
        self.thresholds.ssd_hot_c = self
            .thresholds
            .ssd_hot_c
            .max(self.thresholds.ssd_warn_c + 2.0)
            .min(95.0);
        for curve in &mut self.curves {
            for pt in &mut curve.points {
                pt[0] = pt[0].clamp(20, 105);
            }
            curve.points.truncate(15);
        }
    }

    pub fn resolve_path(explicit: Option<&Path>) -> PathBuf {
        if let Some(p) = explicit {
            return p.to_path_buf();
        }
        let etc = PathBuf::from(ETC_CONFIG_PATH);
        if etc.is_file() {
            return etc;
        }
        if let Some(cfg_dir) = dirs::config_dir() {
            let xdg = cfg_dir.join("aorus-fan").join("config.toml");
            if xdg.is_file() {
                return xdg;
            }
            return xdg;
        }
        etc
    }

    pub fn load(explicit: Option<&Path>) -> (Self, PathBuf) {
        let path = Self::resolve_path(explicit);
        let mut cfg = fs::read_to_string(&path)
            .ok()
            .and_then(|raw| toml::from_str::<Self>(&raw).ok())
            .unwrap_or_default();
        cfg.validate();
        (cfg, path)
    }

    pub fn save_atomic(&self, path: &Path) -> Result<()> {
        let mut validated = self.clone();
        validated.validate();
        let serialized = toml::to_string_pretty(&validated).context("serialize config to TOML")?;
        atomic_write_text(path, &serialized, 0o644)
    }
}

pub fn load_saved_state() -> Option<SavedState> {
    let path = Path::new(PREV_STATE_PATH);
    if !path.is_file() || path.is_symlink() {
        return None;
    }
    let raw = fs::read_to_string(path).ok()?;
    let mut state = toml::from_str::<SavedState>(&raw).ok()?;
    state.prev_mode = state.prev_mode.min(5);
    state.prev_custom_speed = state.prev_custom_speed.min(229);
    state.prev_thermal_target = state.prev_thermal_target.min(1);
    Some(state)
}

pub fn save_prev_state(state: &SavedState) -> Result<()> {
    let serialized = toml::to_string_pretty(state).context("serialize hotkey prev-state")?;
    atomic_write_text(Path::new(PREV_STATE_PATH), &serialized, 0o644)
}

pub fn clear_prev_state() {
    let _ = fs::remove_file(PREV_STATE_PATH);
}

/// Refuses symlinks and writes atomically via sibling temp file + fsync + rename.
pub fn atomic_write_text(path: &Path, content: &str, mode: u32) -> Result<()> {
    if let Ok(meta) = fs::symlink_metadata(path)
        && meta.file_type().is_symlink()
    {
        bail!("refusing to write through symlink: {}", path.display());
    }
    if let Some(parent) = path.parent() {
        fs::create_dir_all(parent)
            .with_context(|| format!("create parent dir {}", parent.display()))?;
    }
    let file_name = path
        .file_name()
        .and_then(|n| n.to_str())
        .unwrap_or("config.toml");
    let tmp_path = path.with_file_name(format!(".{file_name}.{}.tmp", std::process::id()));
    {
        let mut file = OpenOptions::new()
            .write(true)
            .create(true)
            .truncate(true)
            .mode(mode)
            .open(&tmp_path)
            .with_context(|| format!("open temp file {}", tmp_path.display()))?;
        file.write_all(content.as_bytes())?;
        file.sync_all()?;
    }
    if let Err(err) = fs::rename(&tmp_path, path) {
        let _ = fs::remove_file(&tmp_path);
        return Err(err).with_context(|| format!("replace {}", path.display()));
    }
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn default_config_roundtrips_and_clamps() {
        let mut cfg = AppConfig::default();
        cfg.hotkey.custom_speed = 250;
        cfg.battery.charge_limit = 20;
        cfg.thresholds.pch_hot_c = 50.0;
        cfg.thresholds.ssd_hot_c = 40.0;
        cfg.validate();
        assert_eq!(cfg.hotkey.custom_speed, 229);
        assert_eq!(cfg.battery.charge_limit, 50);
        assert!(cfg.thresholds.pch_hot_c > cfg.thresholds.pch_warn_c);
        assert!(cfg.thresholds.ssd_hot_c > cfg.thresholds.ssd_warn_c);
        let serialized = toml::to_string_pretty(&cfg).unwrap();
        let decoded: AppConfig = toml::from_str(&serialized).unwrap();
        assert_eq!(decoded.curves.len(), 3);
    }
}
