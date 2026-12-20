mod config;
mod mux;
mod theme;
mod tui;

use std::path::PathBuf;

use anyhow::Result;
use clap::{Parser, Subcommand};

use crate::config::AppConfig;
use crate::mux::{GpuMode, collect_state, reboot_now, write_mux_mode};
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

fn main() -> Result<()> {
    let cli = Cli::parse();
    let (cfg, cfg_path) = AppConfig::load(cli.config.as_deref());

    match cli.command.unwrap_or(Commands::Tui) {
        Commands::Tui => {
            let mut app = MuxTui::new(cfg, cfg_path);
            ratatui::run(|terminal| app.run(terminal))?;
        }
        Commands::Status { json } => {
            let state = collect_state(&cfg);
            if json {
                println!("{}", serde_json::to_string_pretty(&state)?);
            } else {
                println!(
                    "booted: {} | cmos: {} ({}) | reboot_required: {}",
                    state.booted_gpu.as_str(),
                    state.cmos_hex,
                    state.pending_label,
                    state.reboot_required
                );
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
