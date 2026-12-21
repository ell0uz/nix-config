mod config;
mod sysfs;
mod theme;
mod tui;

use std::os::unix::process::CommandExt;
use std::path::{Path, PathBuf};
use std::process::Command;

use anyhow::{Context, Result};
use clap::{Parser, Subcommand};

use crate::config::AppConfig;
use crate::sysfs::{
    StatusSnapshot, apply_fan_mode, ensure_driver, mode_name, parse_mode, toggle_hotkey_profile,
    write_sysfs_u8,
};
use crate::tui::FanTui;

#[derive(Parser)]
#[command(
    name = "aorus-fan",
    version,
    about = "AORUS fan, thermal, and Intel PCH controller"
)]
struct Cli {
    /// Override path to TOML config file.
    #[arg(long, global = true)]
    config: Option<PathBuf>,

    #[command(subcommand)]
    command: Option<Commands>,
}

#[derive(Subcommand)]
enum Commands {
    /// Launch the borderless live TUI (default).
    Tui,
    /// Print current EC, hwmon, Intel PCH, and SSD status.
    Status {
        #[arg(long)]
        json: bool,
    },
    /// Set fan mode (0-5 or normal|silent|gaming|custom|auto|fixed) and optional custom speed (0-229).
    Set {
        mode: String,
        #[arg(long)]
        speed: Option<u8>,
    },
    /// Toggle the KEY_PROG2 hotkey profile using /run/aorus-fan/prev-state.toml.
    Toggle,
    /// Set battery charge limit (50-100).
    Charge {
        limit: u8,
        #[arg(long)]
        custom: Option<bool>,
    },
    /// Set NVIDIA thermal target (~55C cap): 0 or 1.
    Thermal { value: u8 },
    /// Write the default TOML config template.
    ConfigInit {
        #[arg(long)]
        force: bool,
    },
}

fn ensure_root_with_config(resolved_cfg: &Path) -> Result<()> {
    let is_root = std::fs::read_to_string("/proc/self/status")
        .map(|s| {
            s.lines()
                .any(|l| l.starts_with("Uid:") && l.split_whitespace().nth(1) == Some("0"))
        })
        .unwrap_or(false);

    if !is_root {
        let exe = std::env::current_exe().context("failed to resolve executable path")?;
        let mut args: Vec<std::ffi::OsString> = std::env::args_os().skip(1).collect();

        if !args.iter().any(|a| a == "--config") {
            args.push("--config".into());
            args.push(resolved_cfg.as_os_str().to_os_string());
        }

        let err = Command::new("pkexec").arg(exe).args(args).exec();
        anyhow::bail!("failed to escalate privileges via pkexec: {err}");
    }
    Ok(())
}

fn main() -> Result<()> {
    let cli = Cli::parse();
    let (cfg, cfg_path) = AppConfig::load(cli.config.as_deref());
    let command = cli.command.unwrap_or(Commands::Tui);

    if matches!(
        command,
        Commands::Tui
            | Commands::Set { .. }
            | Commands::Toggle
            | Commands::Charge { .. }
            | Commands::Thermal { .. }
    ) {
        ensure_root_with_config(&cfg_path)?;
    }

    match command {
        Commands::Tui => {
            let mut app = FanTui::new(cfg, cfg_path);
            ratatui::run(|terminal| app.run(terminal))?;
        }
        Commands::Status { json } => {
            let snap = StatusSnapshot::collect(&cfg.thresholds);
            if json {
                println!("{}", serde_json::to_string_pretty(&snap)?);
            } else {
                let pch = snap
                    .pch
                    .as_ref()
                    .map(|p| format!("{:.1}°C ({})", p.temp_c, p.source))
                    .unwrap_or_else(|| "not detected".into());
                let ssd = if snap.ssds.is_empty() {
                    "not detected".into()
                } else {
                    snap.ssds
                        .iter()
                        .map(|s| format!("{:.1}°C ({})", s.temp_c, s.source))
                        .collect::<Vec<_>>()
                        .join(", ")
                };
                let ratio = snap
                    .temp_fan_ratio
                    .map(|r| format!("{r:.2}°C/%"))
                    .unwrap_or_else(|| "N/A".into());
                println!(
                    "mode: {} [{}] | cpu: {:?}°C | gpu: {:?}°C | pch: {} | ssd: {} | duty: {}% | ratio: {}",
                    mode_name(snap.fan_mode),
                    snap.fan_mode,
                    snap.cpu_temp_c,
                    snap.gpu_temp_c,
                    pch,
                    ssd,
                    snap.avg_duty_pct,
                    ratio
                );
            }
        }
        Commands::Set { mode, speed } => {
            ensure_driver()?;
            let parsed = parse_mode(&mode)?;
            apply_fan_mode(&cfg, parsed, speed)?;
            println!("fan mode set to {} [{parsed}]", mode_name(parsed));
        }
        Commands::Toggle => {
            ensure_driver()?;
            let msg = toggle_hotkey_profile(&cfg)?;
            println!("{msg}");
        }
        Commands::Charge { limit, custom } => {
            ensure_driver()?;
            let clamped = limit.clamp(50, 100);
            if let Some(enabled) = custom {
                write_sysfs_u8("charge_mode", u8::from(enabled))?;
            }
            write_sysfs_u8("charge_limit", clamped)?;
            println!("charge limit set to {clamped}%");
        }
        Commands::Thermal { value } => {
            ensure_driver()?;
            let clamped = value.min(1);
            write_sysfs_u8("nv_thermal_target", clamped)?;
            println!("nv_thermal_target set to {clamped}");
        }
        Commands::ConfigInit { force } => {
            if cfg_path.exists() && !force {
                anyhow::bail!(
                    "{} already exists (pass --force to overwrite)",
                    cfg_path.display()
                );
            }
            cfg.save_atomic(&cfg_path)?;
            println!("wrote {}", cfg_path.display());
        }
    }
    Ok(())
}
