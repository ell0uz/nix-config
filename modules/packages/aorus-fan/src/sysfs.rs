use std::fs;
use std::path::{Path, PathBuf};
use std::process::Command;

use anyhow::{Context, Result, bail};
use serde::Serialize;

use crate::config::{
    AppConfig, SavedState, ThresholdsConfig, clear_prev_state, load_saved_state, save_prev_state,
};

pub const SYSFS_DIR: &str = "/sys/devices/platform/aorus_laptop";
pub const HWMON_ROOT: &str = "/sys/class/hwmon";
pub const THERMAL_ROOT: &str = "/sys/class/thermal";

pub const MODE_NAMES: [&str; 6] = ["Normal", "Silent", "Gaming", "Custom", "Auto", "Fixed"];

pub fn mode_name(mode: u8) -> &'static str {
    MODE_NAMES.get(mode as usize).copied().unwrap_or("Unknown")
}

pub fn parse_mode(raw: &str) -> Result<u8> {
    match raw.trim().to_ascii_lowercase().as_str() {
        "0" | "normal" => Ok(0),
        "1" | "silent" | "quiet" => Ok(1),
        "2" | "gaming" => Ok(2),
        "3" | "custom" => Ok(3),
        "4" | "auto" => Ok(4),
        "5" | "fixed" | "max" => Ok(5),
        other => bail!(
            "invalid fan mode '{other}' (expected 0-5 or normal|silent|gaming|custom|auto|fixed)"
        ),
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize)]
#[serde(rename_all = "snake_case")]
pub enum HealthLevel {
    Cool,
    Warm,
    Hot,
    PchHigh,
    SsdHigh,
}

impl HealthLevel {
    pub fn chip_label(
        self,
        cpu_c: Option<f64>,
        pch_c: Option<f64>,
        ssd_c: Option<f64>,
        duty_pct: u8,
    ) -> String {
        match self {
            Self::PchHigh => format!("pch {:.0}°c", pch_c.unwrap_or(0.0)),
            Self::SsdHigh => format!("ssd {:.0}°c", ssd_c.unwrap_or(0.0)),
            Self::Hot => format!("hot · {:.0}°/{}%", cpu_c.unwrap_or(0.0), duty_pct),
            Self::Warm => format!("warm · {:.0}°/{}%", cpu_c.unwrap_or(0.0), duty_pct),
            Self::Cool => format!("cool · {:.0}°/{}%", cpu_c.unwrap_or(0.0), duty_pct),
        }
    }
}

#[derive(Debug, Clone, Serialize)]
pub struct PchSensorReading {
    pub source: String,
    pub temp_c: f64,
}

#[derive(Debug, Clone, Serialize)]
pub struct SsdSensorReading {
    pub source: String,
    pub temp_c: f64,
}

#[derive(Debug, Clone, Serialize)]
pub struct StatusSnapshot {
    pub driver_available: bool,
    pub writable: bool,
    pub fan_mode: u8,
    pub fan_mode_name: String,
    pub custom_speed: u8,
    pub ec_cpu_pwm: Option<u8>,
    pub cpu_temp_c: Option<f64>,
    pub gpu_temp_c: Option<f64>,
    pub pch: Option<PchSensorReading>,
    pub ssd: Option<SsdSensorReading>,
    pub ssds: Vec<SsdSensorReading>,
    pub cpu_rpm: Option<u32>,
    pub gpu_rpm: Option<u32>,
    pub cpu_pwm: Option<u8>,
    pub gpu_pwm: Option<u8>,
    pub cpu_pwm_mode: String,
    pub gpu_pwm_mode: String,
    pub thermal_target: bool,
    pub charge_custom_mode: bool,
    pub charge_limit: u8,
    pub gpu_boost: bool,
    pub battery_cycles: Option<u32>,
    pub usb_charge_s3: bool,
    pub usb_charge_s4: bool,
    pub power_on_time: String,
    pub hotkey_toggle_active: bool,
    pub avg_duty_pct: u8,
    pub temp_fan_ratio: Option<f64>,
    pub health: HealthLevel,
}

impl StatusSnapshot {
    pub fn collect(thresholds: &ThresholdsConfig) -> Self {
        let sysfs = Path::new(SYSFS_DIR);
        let driver_available = sysfs.is_dir();
        let writable = can_write_sysfs();

        let fan_mode = read_u8(sysfs.join("fan_mode")).unwrap_or(0).min(5);
        let custom_speed = read_u8(sysfs.join("fan_custom_speed"))
            .unwrap_or(114)
            .min(229);
        let ec_cpu_pwm = read_u8(sysfs.join("fan_pwm"));
        let thermal_target = read_u8(sysfs.join("nv_thermal_target")).unwrap_or(0) == 1;
        let charge_custom_mode = read_u8(sysfs.join("charge_mode")).unwrap_or(0) == 1;
        let charge_limit = read_u8(sysfs.join("charge_limit"))
            .unwrap_or(80)
            .clamp(50, 100);
        let gpu_boost = read_u8(sysfs.join("gpu_boost")).unwrap_or(0) == 1;
        let battery_cycles = read_u32(sysfs.join("battery_cycle"));
        let usb_charge_s3 = read_u8(sysfs.join("usb_charge_s3_toggle")).unwrap_or(0) == 1;
        let usb_charge_s4 = read_u8(sysfs.join("usb_charge_s4_toggle")).unwrap_or(0) == 1;
        let power_on_time =
            read_trimmed(sysfs.join("power_on_time")).unwrap_or_else(|| "N/A".into());

        let hwmon = find_hwmon_by_name("aorus_laptop");
        let (
            cpu_rpm,
            gpu_rpm,
            cpu_pwm,
            gpu_pwm,
            cpu_pwm_mode,
            gpu_pwm_mode,
            mut cpu_temp_c,
            mut gpu_temp_c,
        ) = if let Some(dir) = hwmon {
            let c_rpm = read_u32(dir.join("fan1_input"));
            let g_rpm = read_u32(dir.join("fan2_input"));
            let c_pwm = read_u8(dir.join("pwm1"));
            let g_pwm = read_u8(dir.join("pwm2"));
            let c_mode = decode_hwmon_enable(read_u8(dir.join("pwm1_enable")));
            let g_mode = decode_hwmon_enable(read_u8(dir.join("pwm2_enable")));
            let (c_t, g_t) = read_aorus_temps(&dir);
            (c_rpm, g_rpm, c_pwm, g_pwm, c_mode, g_mode, c_t, g_t)
        } else {
            (
                None,
                None,
                None,
                None,
                "N/A".into(),
                "N/A".into(),
                None,
                None,
            )
        };

        if cpu_temp_c.is_none() {
            cpu_temp_c = find_thermal_zone_temp(&["x86_pkg_temp", "coretemp"]);
        }
        if gpu_temp_c.is_none() {
            gpu_temp_c = find_hwmon_temp_by_prefix("nvidia");
        }

        let pch = find_pch_sensor();
        let ssds = find_ssd_sensors();
        let ssd = ssds
            .iter()
            .max_by(|a, b| a.temp_c.total_cmp(&b.temp_c))
            .cloned();

        let duty_vals: Vec<f64> = [cpu_pwm, gpu_pwm]
            .into_iter()
            .flatten()
            .map(|p| (p as f64 / 255.0) * 100.0)
            .collect();
        let avg_duty_pct = if duty_vals.is_empty() {
            ((custom_speed as f64 / 229.0) * 100.0).round() as u8
        } else {
            (duty_vals.iter().sum::<f64>() / duty_vals.len() as f64).round() as u8
        };

        let worst_temp = [
            cpu_temp_c,
            gpu_temp_c,
            pch.as_ref().map(|p| p.temp_c),
            ssd.as_ref().map(|s| s.temp_c),
        ]
        .into_iter()
        .flatten()
        .fold(None::<f64>, |acc, v| Some(acc.map_or(v, |a| a.max(v))));

        let temp_fan_ratio = match (worst_temp, avg_duty_pct) {
            (Some(t), d) if d > 0 => Some(t / d as f64),
            _ => None,
        };

        let health = classify_health(
            cpu_temp_c,
            gpu_temp_c,
            pch.as_ref().map(|p| p.temp_c),
            ssd.as_ref().map(|s| s.temp_c),
            thresholds,
        );

        Self {
            driver_available,
            writable,
            fan_mode,
            fan_mode_name: mode_name(fan_mode).to_string(),
            custom_speed,
            ec_cpu_pwm,
            cpu_temp_c,
            gpu_temp_c,
            pch,
            ssd,
            ssds,
            cpu_rpm,
            gpu_rpm,
            cpu_pwm,
            gpu_pwm,
            cpu_pwm_mode,
            gpu_pwm_mode,
            thermal_target,
            charge_custom_mode,
            charge_limit,
            gpu_boost,
            battery_cycles,
            usb_charge_s3,
            usb_charge_s4,
            power_on_time,
            hotkey_toggle_active: load_saved_state().is_some(),
            avg_duty_pct,
            temp_fan_ratio,
            health,
        }
    }
}

pub fn classify_health(
    cpu_c: Option<f64>,
    gpu_c: Option<f64>,
    pch_c: Option<f64>,
    ssd_c: Option<f64>,
    t: &ThresholdsConfig,
) -> HealthLevel {
    // Surface Intel PCH and SSD heat early so silent throttling is visible immediately.
    if pch_c.is_some_and(|v| v >= t.pch_hot_c) {
        return HealthLevel::PchHigh;
    }
    if ssd_c.is_some_and(|v| v >= t.ssd_hot_c) {
        return HealthLevel::SsdHigh;
    }
    if cpu_c.is_some_and(|v| v >= t.cpu_hot_c) || gpu_c.is_some_and(|v| v >= t.gpu_hot_c) {
        return HealthLevel::Hot;
    }
    if pch_c.is_some_and(|v| v >= t.pch_warn_c)
        || ssd_c.is_some_and(|v| v >= t.ssd_warn_c)
        || cpu_c.is_some_and(|v| v >= t.cpu_warn_c)
        || gpu_c.is_some_and(|v| v >= t.gpu_warn_c)
    {
        return HealthLevel::Warm;
    }
    HealthLevel::Cool
}

/// Discovers Intel PCH temperature via `/sys/class/hwmon` (`pch_*` drivers or `PCH` labels)
/// and falls back to `/sys/class/thermal/thermal_zone*`.
pub fn find_pch_sensor() -> Option<PchSensorReading> {
    let hwmon_root = Path::new(HWMON_ROOT);
    if let Ok(entries) = fs::read_dir(hwmon_root) {
        let mut dirs: Vec<PathBuf> = entries.flatten().map(|e| e.path()).collect();
        dirs.sort();
        for dir in &dirs {
            let name = read_trimmed(dir.join("name"))
                .unwrap_or_default()
                .to_ascii_lowercase();
            if name.starts_with("pch")
                && let Some(mc) = read_i64(dir.join("temp1_input"))
            {
                return Some(PchSensorReading {
                    source: name,
                    temp_c: mc as f64 / 1000.0,
                });
            }
            for idx in 1..=8 {
                let label = read_trimmed(dir.join(format!("temp{idx}_label")))
                    .unwrap_or_default()
                    .to_ascii_lowercase();
                if label.contains("pch")
                    && let Some(mc) = read_i64(dir.join(format!("temp{idx}_input")))
                {
                    return Some(PchSensorReading {
                        source: format!("{name}:{label}"),
                        temp_c: mc as f64 / 1000.0,
                    });
                }
            }
        }
    }

    let thermal_root = Path::new(THERMAL_ROOT);
    if let Ok(entries) = fs::read_dir(thermal_root) {
        let mut dirs: Vec<PathBuf> = entries.flatten().map(|e| e.path()).collect();
        dirs.sort();
        for dir in dirs {
            let tz_type = read_trimmed(dir.join("type"))
                .unwrap_or_default()
                .to_ascii_lowercase();
            if tz_type.contains("pch")
                && let Some(mc) = read_i64(dir.join("temp"))
            {
                return Some(PchSensorReading {
                    source: tz_type,
                    temp_c: mc as f64 / 1000.0,
                });
            }
        }
    }
    None
}

/// Discovers NVMe and SATA SSD temperatures via `/sys/class/hwmon` (`nvme*`, `drivetemp*`).
pub fn find_ssd_sensors() -> Vec<SsdSensorReading> {
    let mut readings = Vec::new();
    let Ok(entries) = fs::read_dir(HWMON_ROOT) else {
        return readings;
    };
    let mut dirs: Vec<PathBuf> = entries.flatten().map(|e| e.path()).collect();
    dirs.sort();
    for dir in dirs {
        let name = read_trimmed(dir.join("name"))
            .unwrap_or_default()
            .to_ascii_lowercase();
        if !name.starts_with("nvme") && !name.starts_with("drivetemp") {
            continue;
        }
        // Prefer the Composite sensor on NVMe drives; fall back to temp1_input.
        let mut chosen_mc = None;
        for idx in 1..=8 {
            let label = read_trimmed(dir.join(format!("temp{idx}_label")))
                .unwrap_or_default()
                .to_ascii_lowercase();
            if label.contains("composite") {
                chosen_mc = read_i64(dir.join(format!("temp{idx}_input")));
                if chosen_mc.is_some() {
                    break;
                }
            }
        }
        let Some(mc) = chosen_mc.or_else(|| read_i64(dir.join("temp1_input"))) else {
            continue;
        };
        let temp_c = mc as f64 / 1000.0;
        if !(0.0..=150.0).contains(&temp_c) {
            continue;
        }
        readings.push(SsdSensorReading {
            source: ssd_source_name(&dir, &name),
            temp_c,
        });
    }
    readings
}

fn ssd_source_name(dir: &Path, driver_name: &str) -> String {
    if driver_name.starts_with("nvme")
        && let Ok(canon) = fs::canonicalize(dir)
    {
        for comp in canon.components() {
            let s = comp.as_os_str().to_string_lossy();
            if s.starts_with("nvme")
                && s.len() > 4
                && s.as_bytes()[4..].iter().all(|b| b.is_ascii_digit())
            {
                return s.into_owned();
            }
        }
    }
    if let Some(model) = read_trimmed(dir.join("device/model")) {
        let short = model
            .split_whitespace()
            .next()
            .unwrap_or(driver_name)
            .to_ascii_lowercase();
        if !short.is_empty() {
            return format!("{driver_name}:{short}");
        }
    }
    driver_name.to_string()
}

fn find_hwmon_by_name(target: &str) -> Option<PathBuf> {
    let entries = fs::read_dir(HWMON_ROOT).ok()?;
    let mut dirs: Vec<PathBuf> = entries.flatten().map(|e| e.path()).collect();
    dirs.sort();
    dirs.into_iter().find(|dir| {
        read_trimmed(dir.join("name"))
            .map(|n| n == target)
            .unwrap_or(false)
    })
}

fn find_hwmon_temp_by_prefix(prefix: &str) -> Option<f64> {
    let entries = fs::read_dir(HWMON_ROOT).ok()?;
    for entry in entries.flatten() {
        let dir = entry.path();
        let name = read_trimmed(dir.join("name"))
            .unwrap_or_default()
            .to_ascii_lowercase();
        if name.starts_with(prefix)
            && let Some(mc) = read_i64(dir.join("temp1_input"))
        {
            return Some(mc as f64 / 1000.0);
        }
    }
    None
}

fn find_thermal_zone_temp(types: &[&str]) -> Option<f64> {
    let entries = fs::read_dir(THERMAL_ROOT).ok()?;
    for entry in entries.flatten() {
        let dir = entry.path();
        let tz = read_trimmed(dir.join("type"))
            .unwrap_or_default()
            .to_ascii_lowercase();
        if types.iter().any(|t| tz.contains(t))
            && let Some(mc) = read_i64(dir.join("temp"))
        {
            return Some(mc as f64 / 1000.0);
        }
    }
    None
}

fn read_aorus_temps(dir: &Path) -> (Option<f64>, Option<f64>) {
    let mut cpu = None;
    let mut gpu = None;
    for idx in 1..=3 {
        let label = read_trimmed(dir.join(format!("temp{idx}_label")))
            .unwrap_or_default()
            .to_ascii_lowercase();
        let temp = read_i64(dir.join(format!("temp{idx}_input"))).map(|mc| mc as f64 / 1000.0);
        if label.contains("cpu") || (idx == 1 && label.is_empty()) {
            cpu = cpu.or(temp);
        } else if label.contains("gpu") || (idx == 2 && label.is_empty()) {
            gpu = gpu.or(temp);
        }
    }
    (cpu, gpu)
}

fn decode_hwmon_enable(raw: Option<u8>) -> String {
    match raw {
        Some(0) => "Full 100%".into(),
        Some(1) => "Manual PWM".into(),
        Some(2) => "Auto BIOS".into(),
        _ => "Unknown".into(),
    }
}

pub fn can_write_sysfs() -> bool {
    let path = Path::new(SYSFS_DIR).join("fan_mode");
    fs::OpenOptions::new().write(true).open(path).is_ok()
}

pub fn ensure_driver() -> Result<()> {
    if Path::new(SYSFS_DIR).is_dir() {
        return Ok(());
    }
    let _ = Command::new("modprobe").arg("aorus-laptop").status();
    if !Path::new(SYSFS_DIR).is_dir() {
        bail!(
            "{SYSFS_DIR} is not available. Enable 'hardware.aorus-fan.enable = true;' in your NixOS config."
        );
    }
    Ok(())
}

pub fn write_sysfs_u8(node: &str, value: u8) -> Result<()> {
    let path = Path::new(SYSFS_DIR).join(node);
    fs::write(&path, format!("{value}\n"))
        .with_context(|| format!("write {value} to {}", path.display()))
}

pub fn apply_fan_mode(cfg: &AppConfig, mode: u8, custom_speed: Option<u8>) -> Result<()> {
    let validated_mode = mode.min(5);
    write_sysfs_u8("fan_mode", validated_mode)?;
    if let Some(speed) = custom_speed
        && matches!(validated_mode, 4 | 5)
    {
        write_sysfs_u8("fan_custom_speed", speed.min(229))?;
    }
    if cfg.hotkey.quiet_thermal_target {
        let target = u8::from(validated_mode == 1);
        let node = Path::new(SYSFS_DIR).join("nv_thermal_target");
        if node.exists() {
            write_sysfs_u8("nv_thermal_target", target)?;
        }
    }
    Ok(())
}

pub fn read_curve_points() -> Vec<[u8; 2]> {
    let sysfs = Path::new(SYSFS_DIR);
    let idx_path = sysfs.join("fan_curve_index");
    let data_path = sysfs.join("fan_curve_data");
    if !idx_path.exists() || !data_path.exists() {
        return Vec::new();
    }
    let orig_idx = read_u8(&idx_path);
    let mut points = Vec::with_capacity(15);
    for i in 0u8..15 {
        if fs::write(&idx_path, format!("{i}\n")).is_err() {
            break;
        }
        if let Some(raw) = read_u32(&data_path) {
            let temp = (raw & 0xFF) as u8;
            let speed = ((raw >> 8) & 0xFF) as u8;
            points.push([temp, speed]);
        }
    }
    if let Some(orig) = orig_idx {
        let _ = fs::write(&idx_path, format!("{orig}\n"));
    }
    points
}

pub fn write_curve_points(points: &[[u8; 2]]) -> Result<()> {
    let sysfs = Path::new(SYSFS_DIR);
    let idx_path = sysfs.join("fan_curve_index");
    let data_path = sysfs.join("fan_curve_data");
    for (i, &[temp, speed]) in points.iter().take(15).enumerate() {
        let clamped_temp = temp.clamp(20, 105);
        let packed = (clamped_temp as u32) | ((speed as u32) << 8);
        fs::write(&idx_path, format!("{i}\n"))
            .with_context(|| format!("select curve index {i}"))?;
        fs::write(&data_path, format!("{packed}\n"))
            .with_context(|| format!("write curve point {i} ({clamped_temp}°C -> {speed}/255)"))?;
    }
    Ok(())
}

pub fn toggle_hotkey_profile(cfg: &AppConfig) -> Result<String> {
    if let Some(saved) = load_saved_state() {
        write_sysfs_u8("fan_mode", saved.prev_mode)?;
        if matches!(saved.prev_mode, 4 | 5) {
            write_sysfs_u8("fan_custom_speed", saved.prev_custom_speed)?;
        }
        if Path::new(SYSFS_DIR).join("nv_thermal_target").exists() {
            write_sysfs_u8("nv_thermal_target", saved.prev_thermal_target)?;
        }
        clear_prev_state();
        return Ok(format!(
            "restored {} [{}]",
            mode_name(saved.prev_mode),
            saved.prev_mode
        ));
    }

    let snap = StatusSnapshot::collect(&cfg.thresholds);
    save_prev_state(&SavedState {
        prev_mode: snap.fan_mode,
        prev_custom_speed: snap.custom_speed,
        prev_thermal_target: u8::from(snap.thermal_target),
    })?;
    apply_fan_mode(cfg, cfg.hotkey.mode, Some(cfg.hotkey.custom_speed))?;
    Ok(format!(
        "hotkey active: {} [{}] (speed {})",
        mode_name(cfg.hotkey.mode),
        cfg.hotkey.mode,
        cfg.hotkey.custom_speed
    ))
}

fn read_trimmed(path: impl AsRef<Path>) -> Option<String> {
    let raw = fs::read_to_string(path).ok()?;
    let trimmed = raw.trim();
    if trimmed.is_empty() {
        None
    } else {
        Some(trimmed.to_string())
    }
}

fn read_u8(path: impl AsRef<Path>) -> Option<u8> {
    read_trimmed(path)?.parse().ok()
}

fn read_u32(path: impl AsRef<Path>) -> Option<u32> {
    read_trimmed(path)?.parse().ok()
}

fn read_i64(path: impl AsRef<Path>) -> Option<i64> {
    read_trimmed(path)?.parse().ok()
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn pch_hot_takes_priority_over_cpu_warm() {
        let t = ThresholdsConfig::default();
        let level = classify_health(Some(76.0), Some(60.0), Some(80.0), Some(40.0), &t);
        assert_eq!(level, HealthLevel::PchHigh);
    }

    #[test]
    fn ssd_hot_surfaces_alert() {
        let t = ThresholdsConfig::default();
        let level = classify_health(Some(55.0), Some(50.0), Some(50.0), Some(72.0), &t);
        assert_eq!(level, HealthLevel::SsdHigh);
    }

    #[test]
    fn mode_aliases_resolve() {
        assert_eq!(parse_mode("quiet").unwrap(), 1);
        assert_eq!(parse_mode("MAX").unwrap(), 5);
        assert!(parse_mode("turbo").is_err());
    }
}
