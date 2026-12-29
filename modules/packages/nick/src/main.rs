mod config;
mod repo;
mod theme;
mod tui;

use std::fs;
use std::io::IsTerminal;
use std::path::PathBuf;
use std::process::Command;

use anyhow::Result;
use clap::{Parser, Subcommand};

use crate::config::AppConfig;
use crate::repo::{discover_hosts, discover_specialisations, run_doctor};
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
    /// List configured NixOS hosts discovered from modules/flake/hosts.nix.
    Hosts,
    /// List available NixOS specialisations from the repo and live system profile.
    Specs,
    /// Run a named command from built-ins or TOML config.
    Run {
        id: String,
        #[arg(long)]
        host: Option<String>,
        #[arg(long)]
        spec: Option<String>,
        #[arg(long)]
        yes: bool,
    },
    /// Read a configured Markdown guide (uses leaf/glow/bat on TTY when available).
    Guide { topic: String },
    /// Open the configured editor at the repository root.
    Edit,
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
    let repo_root = cfg.resolve_repo_root();

    match cli.command.unwrap_or(Commands::Menu) {
        Commands::Menu => {
            let mut app = NickTui::new(cfg, cfg_path, repo_root);
            ratatui::run(|terminal| app.run(terminal))?;
        }
        Commands::Hosts => {
            for host in discover_hosts(&repo_root) {
                println!(
                    "{}  {}  {}  [{}]",
                    host.name,
                    host.system,
                    host.state_version,
                    host.flags.join(", ")
                );
            }
        }
        Commands::Specs => {
            for spec in discover_specialisations(&repo_root) {
                let state = if spec.built { "built" } else { "declared" };
                println!("{:<14} {:<10} {}", spec.name, state, spec.source);
            }
        }
        Commands::Run {
            id,
            host,
            spec,
            yes,
        } => {
            let merged = cfg.merged_commands();
            let Some(cmd) = merged.iter().find(|c| c.id == id) else {
                anyhow::bail!("unknown command id '{id}'");
            };
            let target = host.as_deref().unwrap_or(&cfg.defaults.host);
            let target_spec = spec.as_deref().or(cfg.defaults.specialisation.as_deref());
            let resolved = cmd.resolve(&cfg.defaults.flake_ref, target, target_spec);
            if cmd.mutating && cfg.defaults.require_confirm && !yes {
                anyhow::bail!("mutating command requires --yes: {resolved}");
            }
            let status = Command::new("bash")
                .args(["-c", &resolved])
                .current_dir(&repo_root)
                .status()?;
            if !status.success() {
                anyhow::bail!("command exited with {status}");
            }
        }
        Commands::Guide { topic } => {
            let Some(rel_path) = cfg.guides.get(&topic) else {
                anyhow::bail!("unknown guide topic '{topic}'");
            };
            let guide_path = repo_root.join(rel_path);
            if std::io::stdout().is_terminal()
                && let Some(reader) = cfg.resolve_guide_reader()
            {
                let mut parts = reader.split_whitespace();
                if let Some(bin) = parts.next() {
                    let status = Command::new(&bin)
                        .args(parts)
                        .arg(&guide_path)
                        .current_dir(&repo_root)
                        .status()?;
                    if !status.success() {
                        anyhow::bail!("{bin} exited with {status}");
                    }
                    return Ok(());
                }
            }
            print!("{}", fs::read_to_string(&guide_path)?);
        }
        Commands::Edit => {
            let editor = cfg.resolve_editor();
            let mut parts = shell_words::split(&editor)
                .map_err(|e| anyhow::anyhow!("invalid editor command: {e}"))?
                .into_iter();

            let bin = parts.next().unwrap_or_else(|| "vi".to_string());
            let status = Command::new(&bin)
                .args(parts)
                .arg(&repo_root)
                .current_dir(&repo_root)
                .status()?;

            if !status.success() {
                anyhow::bail!("{bin} exited with {status}");
            }
        }
        Commands::Doctor => {
            for check in run_doctor(&repo_root) {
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
