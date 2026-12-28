mod config;
mod mux;
mod theme;
mod tui;

use std::os::unix::process::CommandExt;
use std::path::{Path, PathBuf};
use std::process::Command;

use anyhow::{Context, Result};
use clap::{Parser, Subcommand};

use crate::config::AppConfig;
use crate::mux::{CmosStatus, GpuMode, collect_state, reboot_now, write_mux_mode};
use crate::tui::MuxTui;

#[derive(Parser)]
#[command(
    name = "aorus-mux",
    version,
    about = "AORUS 15P KC hardware GPU MUX switcher"
)]
struct Cli {
    #[arg(long, global = true)]
    config: Option<PathBuf>,

    #[command(subcommand)]
    command: Option<Commands>,
}

#[derive(Subcommand)]
enum Commands {
    /// Launch the borderless MUX switcher TUI (default).
    Tui,
    /// Print booted GPU and pending CMOS state.
    Status {
        #[arg(long)]
        json: bool,
        #[arg(long)]
        debug: bool,
    },
    /// Switch CMOS routing to Intel MSHybrid (0x00).
    Intel {
        #[arg(long)]
        reboot: bool,
    },
    /// Switch CMOS routing to NVIDIA dGPU-only (0x01).
    Nvidia {
        #[arg(long)]
        reboot: bool,
    },
    /// Toggle between Intel and NVIDIA CMOS modes.
    Toggle,
    /// Write default TOML configuration file.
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

    if !matches!(command, Commands::ConfigInit { .. }) {
        ensure_root_with_config(&cfg_path)?;
    }

    match command {
        Commands::Tui => {
            let mut app = MuxTui::new(cfg, cfg_path);
            ratatui::run(|terminal| app.run(terminal))?;
        }
        Commands::Status { json, debug } => {
            let state = collect_state(&cfg);
            if json {
                println!("{}", serde_json::to_string_pretty(&state)?);
            } else {
                println!(
                    "booted: {} | cmos: {} ({}) | reboot_required: {}",
                    state.booted_gpu.as_str(),
                    if state.cmos_hex.is_empty() {
                        "unavailable"
                    } else {
                        &state.cmos_hex
                    },
                    state.pending_label,
                    state.reboot_required
                );
                println!("{}", state.booted_report.summary_line());
                if debug {
                    print!("{}", state.booted_report.debug_dump());
                }
            }
        }
        Commands::Intel { reboot } => {
            write_mux_mode(&cfg, GpuMode::Intel)?;
            println!("CMOS set to {}", cfg.labels.intel);
            if reboot {
                reboot_now()?;
            }
        }
        Commands::Nvidia { reboot } => {
            write_mux_mode(&cfg, GpuMode::Nvidia)?;
            println!("CMOS set to {}", cfg.labels.nvidia);
            if reboot {
                reboot_now()?;
            }
        }
        Commands::Toggle => {
            let state = collect_state(&cfg);
            if state.cmos_status == CmosStatus::LockError {
                anyhow::bail!("cannot toggle CMOS while ACPI lock is unavailable");
            }
            let next = match state.pending_gpu {
                GpuMode::Intel => GpuMode::Nvidia,
                _ => GpuMode::Intel,
            };
            write_mux_mode(&cfg, next)?;
            println!("toggled CMOS to {}", next.as_str());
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
