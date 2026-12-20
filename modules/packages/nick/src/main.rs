mod config;
mod repo;
mod theme;
mod tui;

use std::fs;
use std::path::PathBuf;
use std::process::Command;

use anyhow::Result;
use clap::{Parser, Subcommand};

use crate::config::AppConfig;
use crate::repo::{discover_hosts, run_doctor};
use crate::tui::NickTui;

#[derive(Parser)]
#[command(
    name = "nick",
    version,
    about = "Borderless Rust operator console for ell0uz/nix-config"
)]
struct Cli {
    #[arg(long, global = true)]
    config: Option<PathBuf>,

    #[command(subcommand)]
    command: Option<Commands>,
}

#[derive(Subcommand)]
enum Commands {
    /// Launch the interactive TUI (default).
    Menu,
    /// List configured NixOS hosts discovered from modules/hosts.nix.
    Hosts,
    /// Run a named command from built-ins or TOML config.
    Run {
        id: String,
        #[arg(long)]
        host: Option<String>,
        #[arg(long)]
        yes: bool,
    },
    /// Read a configured Markdown guide.
    Guide { topic: String },
    /// Run read-only repository and environment health checks.
    Doctor,
    /// Write the starter TOML config file.
    ConfigInit {
        #[arg(long)]
        force: bool,
    },
}

fn main() -> Result<()> {
    let cli = Cli::parse();
    let (cfg, cfg_path) = AppConfig::load(cli.config.as_deref());

    match cli.command.unwrap_or(Commands::Menu) {
        Commands::Menu => {
            let mut app = NickTui::new(cfg, cfg_path);
            ratatui::run(|terminal| app.run(terminal))?;
        }
        Commands::Hosts => {
            for host in discover_hosts() {
                println!(
                    "{}  {}  [{}]",
                    host.name,
                    host.system,
                    host.flags.join(", ")
                );
            }
        }
        Commands::Run { id, host, yes } => {
            let merged = cfg.merged_commands();
            let Some(cmd) = merged.iter().find(|c| c.id == id) else {
                anyhow::bail!("unknown command id '{id}'");
            };
            let target = host.as_deref().unwrap_or(&cfg.defaults.host);
            let resolved = cmd.resolve(&cfg.defaults.flake_ref, target);
            if cmd.mutating && cfg.defaults.require_confirm && !yes {
                anyhow::bail!("mutating command requires --yes: {resolved}");
            }
            let status = Command::new("bash").args(["-c", &resolved]).status()?;
            if !status.success() {
                anyhow::bail!("command exited with {status}");
            }
        }
        Commands::Guide { topic } => {
            let Some(rel_path) = cfg.guides.get(&topic) else {
                anyhow::bail!("unknown guide topic '{topic}'");
            };
            print!("{}", fs::read_to_string(rel_path)?);
        }
        Commands::Doctor => {
            for check in run_doctor() {
                println!("[{}] {} — {}", check.status, check.name, check.detail);
            }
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
