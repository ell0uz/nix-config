use std::fs;
use std::path::{Path, PathBuf};
use std::process::Command;
use std::time::{Duration, Instant};

use anyhow::Result;
use crossterm::event::{self, Event, KeyCode, KeyEventKind, KeyModifiers};
use ratatui::{
    DefaultTerminal, Frame,
    layout::{Constraint, Layout, Rect},
    style::{Modifier, Style},
    text::{Line, Span},
    widgets::{Clear, Paragraph, Wrap},
};

use crate::config::{AppConfig, CommandDef};
use crate::repo::{
    DoctorCheck, HostSummary, SpecialisationSummary, discover_hosts, discover_specialisations,
    nix_available, run_doctor,
};
use crate::theme::Theme;

const MIN_COLS: u16 = 36;
const MIN_ROWS: u16 = 8;
const STATUS_TIMEOUT: Duration = Duration::from_secs(1);

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum ActiveView {
    Ops,
    Hosts,
    Specs,
    Guides,
    Doctor,
}

pub struct NickTui {
    cfg: AppConfig,
    cfg_path: PathBuf,
    repo_root: PathBuf,
    view: ActiveView,
    commands: Vec<CommandDef>,
    hosts: Vec<HostSummary>,
    specs: Vec<SpecialisationSummary>,
    checks: Vec<DoctorCheck>,
    active_host: String,
    active_spec: String,
    has_nix: bool,
    filter: String,
    filtering: bool,
    selected_op: usize,
    selected_host: usize,
    selected_spec: usize,
    selected_guide: usize,
    guide_scroll: u16,
    confirm_cmd: Option<CommandDef>,
    show_help: bool,
    status_msg: Option<(String, Instant)>,
}

impl NickTui {
    pub fn new(cfg: AppConfig, cfg_path: PathBuf, repo_root: PathBuf) -> Self {
        let hosts = discover_hosts(&repo_root);
        let active_host = if hosts.iter().any(|h| h.name == cfg.defaults.host) {
            cfg.defaults.host.clone()
        } else {
            hosts
                .first()
                .map(|h| h.name.clone())
                .unwrap_or_else(|| "umbreon".into())
        };
        let specs = discover_specialisations(&repo_root);
        let active_spec = cfg
            .defaults
            .specialisation
            .as_deref()
            .filter(|s| specs.iter().any(|sp| sp.name == *s))
            .map(str::to_string)
            .unwrap_or_else(|| "default".into());
        let selected_spec = specs
            .iter()
            .position(|sp| sp.name == active_spec)
            .unwrap_or(0);
        let commands = cfg.merged_commands();
        let checks = run_doctor(&repo_root);
        let has_nix = nix_available();
        Self {
            cfg,
            cfg_path,
            repo_root,
            view: ActiveView::Ops,
            commands,
            hosts,
            specs,
            checks,
            active_host,
            active_spec,
            has_nix,
            filter: String::new(),
            filtering: false,
            selected_op: 0,
            selected_host: 0,
            selected_spec,
            selected_guide: 0,
            guide_scroll: 0,
            confirm_cmd: None,
            show_help: false,
            status_msg: None,
        }
    }

    fn set_status(&mut self, msg: impl Into<String>) {
        self.status_msg = Some((msg.into(), Instant::now() + STATUS_TIMEOUT));
    }

    fn clear_expired_status(&mut self) {
        if let Some((_, expires_at)) = &self.status_msg
            && Instant::now() >= *expires_at
        {
            self.status_msg = None;
        }
    }

    fn active_status(&self) -> Option<&str> {
        self.status_msg
            .as_ref()
            .filter(|(_, expires_at)| Instant::now() < *expires_at)
            .map(|(msg, _)| msg.as_str())
    }

    fn filtered_commands(&self) -> Vec<&CommandDef> {
        let q = self.filter.trim().to_ascii_lowercase();
        if q.is_empty() {
            return self.commands.iter().collect();
        }
        self.commands
            .iter()
            .filter(|c| {
                format!("{} {} {} {}", c.id, c.group, c.label, c.cmd)
                    .to_ascii_lowercase()
                    .contains(&q)
            })
            .collect()
    }

    pub fn run(&mut self, terminal: &mut DefaultTerminal) -> Result<()> {
        loop {
            self.clear_expired_status();
            terminal.draw(|frame| self.render(frame))?;
            if event::poll(Duration::from_millis(200))?
                && let Event::Key(key) = event::read()?
                && key.kind == KeyEventKind::Press
                && self.handle_key(terminal, key.code, key.modifiers)?
            {
                break;
            }
        }
        Ok(())
    }

    fn handle_key(
        &mut self,
        terminal: &mut DefaultTerminal,
        code: KeyCode,
        mods: KeyModifiers,
    ) -> Result<bool> {
        if self.filtering {
            match code {
                KeyCode::Esc | KeyCode::Enter => self.filtering = false,
                KeyCode::Backspace => {
                    self.filter.pop();
                    self.selected_op = 0;
                }
                KeyCode::Char(ch) => {
                    self.filter.push(ch);
                    self.selected_op = 0;
                }
                _ => {}
            }
            return Ok(false);
        }

        if let Some(cmd) = self.confirm_cmd.take() {
            match code {
                KeyCode::Char('y') | KeyCode::Enter => {
                    self.run_shell_command(terminal, &cmd)?;
                }
                _ => {
                    self.set_status("cancelled");
                }
            }
            return Ok(false);
        }

        if self.show_help {
            if matches!(code, KeyCode::Esc | KeyCode::Char('?') | KeyCode::Char('q')) {
                self.show_help = false;
            }
            return Ok(false);
        }

        match code {
            KeyCode::Char('q') => return Ok(true),
            KeyCode::Char('c') if mods.contains(KeyModifiers::CONTROL) => return Ok(true),
            KeyCode::Char('?') => self.show_help = true,
            KeyCode::Char('1') => self.view = ActiveView::Ops,
            KeyCode::Char('2') => self.view = ActiveView::Hosts,
            KeyCode::Char('3') => self.view = ActiveView::Specs,
            KeyCode::Char('4') => self.view = ActiveView::Guides,
            KeyCode::Char('5') => self.view = ActiveView::Doctor,
            KeyCode::Tab => {
                self.view = match self.view {
                    ActiveView::Ops => ActiveView::Hosts,
                    ActiveView::Hosts => ActiveView::Specs,
                    ActiveView::Specs => ActiveView::Guides,
                    ActiveView::Guides => ActiveView::Doctor,
                    ActiveView::Doctor => ActiveView::Ops,
                };
            }
            KeyCode::Char('/') if self.view == ActiveView::Ops => {
                self.filtering = true;
            }
            KeyCode::Char('h') if self.view == ActiveView::Ops && !self.hosts.is_empty() => {
                let pos = self
                    .hosts
                    .iter()
                    .position(|h| h.name == self.active_host)
                    .unwrap_or(0);
                let next = (pos + 1) % self.hosts.len();
                self.active_host = self.hosts[next].name.clone();
                self.cfg.defaults.host = self.active_host.clone();
                self.set_status(format!("target host: {}", self.active_host));
            }
            KeyCode::Char('p')
                if matches!(self.view, ActiveView::Ops | ActiveView::Hosts)
                    && !self.specs.is_empty() =>
            {
                let pos = self
                    .specs
                    .iter()
                    .position(|s| s.name == self.active_spec)
                    .unwrap_or(0);
                let next = (pos + 1) % self.specs.len();
                self.active_spec = self.specs[next].name.clone();
                self.selected_spec = next;
                self.cfg.defaults.specialisation = if self.active_spec == "default" {
                    None
                } else {
                    Some(self.active_spec.clone())
                };
                self.set_status(format!("target spec: {}", self.active_spec));
            }
            KeyCode::Char('t') => {
                self.cfg.theme.preset = self.cfg.theme.preset.next();
                self.set_status(format!("theme: {}", self.cfg.theme.preset.label()));
            }
            KeyCode::Char('s') => match self.cfg.save_atomic(&self.cfg_path) {
                Ok(()) => self.set_status(format!("saved {}", self.cfg_path.display())),
                Err(e) => self.set_status(format!("save failed: {e}")),
            },
            KeyCode::Char('e') => {
                self.open_editor(terminal)?;
            }
            KeyCode::Char('o') if self.view == ActiveView::Guides => {
                self.open_guide_reader(terminal)?;
            }
            KeyCode::Char('r') => {
                self.reload_state();
                self.set_status("reloaded repo state");
            }
            KeyCode::Down | KeyCode::Char('j') => match self.view {
                ActiveView::Ops => {
                    let len = self.filtered_commands().len();
                    if len > 0 {
                        self.selected_op = (self.selected_op + 1).min(len - 1);
                    }
                }
                ActiveView::Hosts => {
                    if !self.hosts.is_empty() {
                        self.selected_host = (self.selected_host + 1).min(self.hosts.len() - 1);
                    }
                }
                ActiveView::Specs => {
                    if !self.specs.is_empty() {
                        self.selected_spec = (self.selected_spec + 1).min(self.specs.len() - 1);
                    }
                }
                ActiveView::Guides => {
                    self.guide_scroll = self.guide_scroll.saturating_add(1);
                }
                ActiveView::Doctor => {}
            },
            KeyCode::Up | KeyCode::Char('k') => match self.view {
                ActiveView::Ops => self.selected_op = self.selected_op.saturating_sub(1),
                ActiveView::Hosts => self.selected_host = self.selected_host.saturating_sub(1),
                ActiveView::Specs => self.selected_spec = self.selected_spec.saturating_sub(1),
                ActiveView::Guides => self.guide_scroll = self.guide_scroll.saturating_sub(1),
                ActiveView::Doctor => {}
            },
            KeyCode::Right | KeyCode::Char('l') if self.view == ActiveView::Guides => {
                let len = self.cfg.guides.len();
                if len > 0 {
                    self.selected_guide = (self.selected_guide + 1) % len;
                    self.guide_scroll = 0;
                }
            }
            KeyCode::Left | KeyCode::Char('h') if self.view == ActiveView::Guides => {
                let len = self.cfg.guides.len();
                if len > 0 {
                    self.selected_guide = (self.selected_guide + len - 1) % len;
                    self.guide_scroll = 0;
                }
            }
            KeyCode::Enter => match self.view {
                ActiveView::Ops => {
                    if let Some(cmd) = self
                        .filtered_commands()
                        .get(self.selected_op)
                        .copied()
                        .cloned()
                    {
                        if cmd.mutating && self.cfg.defaults.require_confirm {
                            self.confirm_cmd = Some(cmd);
                        } else {
                            self.run_shell_command(terminal, &cmd)?;
                        }
                    }
                }
                ActiveView::Hosts => {
                    if let Some(host) = self.hosts.get(self.selected_host) {
                        self.active_host = host.name.clone();
                        self.cfg.defaults.host = self.active_host.clone();
                        self.view = ActiveView::Ops;
                        self.set_status(format!("selected host: {}", self.active_host));
                    }
                }
                ActiveView::Specs => {
                    if let Some(spec) = self.specs.get(self.selected_spec) {
                        self.active_spec = spec.name.clone();
                        self.cfg.defaults.specialisation = if self.active_spec == "default" {
                            None
                        } else {
                            Some(self.active_spec.clone())
                        };
                        self.view = ActiveView::Ops;
                        self.set_status(format!("selected spec: {}", self.active_spec));
                    }
                }
                ActiveView::Guides => {
                    self.open_guide_reader(terminal)?;
                }
                _ => {}
            },
            _ => {}
        }
        Ok(false)
    }

    fn reload_state(&mut self) {
        self.commands = self.cfg.merged_commands();
        self.hosts = discover_hosts(&self.repo_root);
        self.specs = discover_specialisations(&self.repo_root);
        if !self.specs.iter().any(|s| s.name == self.active_spec) {
            self.active_spec = "default".into();
        }
        self.checks = run_doctor(&self.repo_root);
        self.has_nix = nix_available();
    }

    fn current_guide_path(&self) -> Option<PathBuf> {
        self.cfg
            .guides
            .values()
            .nth(self.selected_guide)
            .map(|rel| self.repo_root.join(rel))
    }

    fn open_external(
        &mut self,
        terminal: &mut DefaultTerminal,
        program: &str,
        target: &Path,
    ) -> Result<()> {
        let mut parts = program.split_whitespace();
        let Some(bin) = parts.next() else {
            self.set_status("empty command");
            return Ok(());
        };
        ratatui::restore();
        let status = Command::new(bin)
            .args(parts)
            .arg(target)
            .current_dir(&self.repo_root)
            .status();
        *terminal = ratatui::init();
        let msg = match status {
            Ok(s) if s.success() => format!("closed {bin}"),
            Ok(s) => format!("{bin} exited {s}"),
            Err(e) => format!("failed to launch {bin}: {e}"),
        };
        self.set_status(msg);
        Ok(())
    }

    fn open_editor(&mut self, terminal: &mut DefaultTerminal) -> Result<()> {
        let editor = self.cfg.resolve_editor();
        let target = if self.view == ActiveView::Guides {
            self.current_guide_path()
                .unwrap_or_else(|| self.repo_root.clone())
        } else {
            self.repo_root.clone()
        };
        self.open_external(terminal, &editor, &target)?;
        self.reload_state();
        Ok(())
    }

    fn open_guide_reader(&mut self, terminal: &mut DefaultTerminal) -> Result<()> {
        let Some(path) = self.current_guide_path() else {
            return Ok(());
        };
        let Some(reader) = self.cfg.resolve_guide_reader() else {
            self.set_status("no markdown reader found (install leaf or set defaults.pager)");
            return Ok(());
        };
        self.open_external(terminal, &reader, &path)
    }

    fn run_shell_command(
        &mut self,
        terminal: &mut DefaultTerminal,
        cmd: &CommandDef,
    ) -> Result<()> {
        let resolved = cmd.resolve(
            &self.cfg.defaults.flake_ref,
            &self.active_host,
            Some(&self.active_spec),
        );
        ratatui::restore();
        println!("$ {resolved}");
        let status = Command::new("bash")
            .args(["-c", &resolved])
            .current_dir(&self.repo_root)
            .status();
        println!("\nPress Enter to return to nick...");
        let mut _line = String::new();
        let _ = std::io::stdin().read_line(&mut _line);
        *terminal = ratatui::init();
        let msg = match status {
            Ok(s) if s.success() => format!("done: {}", cmd.id),
            Ok(s) => format!("exited {s}: {}", cmd.id),
            Err(e) => format!("error: {e}"),
        };
        self.set_status(msg);
        Ok(())
    }

    fn render(&self, frame: &mut Frame) {
        let theme = Theme::from_preset(self.cfg.theme.preset);
        let area = frame.area();
        if area.width < MIN_COLS || area.height < MIN_ROWS {
            render_too_small(frame, area, &theme);
            return;
        }
        let [top, body, bottom] = Layout::vertical([
            Constraint::Length(1),
            Constraint::Min(0),
            Constraint::Length(1),
        ])
        .areas(area);

        let root_label = self
            .repo_root
            .file_name()
            .and_then(|n| n.to_str())
            .unwrap_or(".");
        let header = Line::from(vec![
            Span::styled("root: ", Style::default().fg(theme.dim)),
            Span::styled(root_label, Style::default().fg(theme.ok)),
            Span::styled(" · host ", Style::default().fg(theme.dim)),
            Span::styled(&self.active_host, Style::default().fg(theme.accent)),
            Span::styled(" · spec ", Style::default().fg(theme.dim)),
            Span::styled(&self.active_spec, Style::default().fg(theme.ok)),
            Span::styled(" · config ", Style::default().fg(theme.dim)),
            Span::styled(
                self.cfg_path
                    .file_name()
                    .and_then(|n| n.to_str())
                    .unwrap_or("defaults"),
                Style::default().fg(theme.info),
            ),
        ]);
        frame.render_widget(Paragraph::new(header), top);

        match self.view {
            ActiveView::Ops => self.render_ops(frame, body, &theme),
            ActiveView::Hosts => self.render_hosts(frame, body, &theme),
            ActiveView::Specs => self.render_specs(frame, body, &theme),
            ActiveView::Guides => self.render_guides(frame, body, &theme),
            ActiveView::Doctor => self.render_doctor(frame, body, &theme),
        }

        self.render_footer(frame, bottom, &theme);

        if let Some(ref cmd) = self.confirm_cmd {
            self.render_confirm(frame, cmd, &theme);
        } else if self.show_help {
            self.render_help(frame, &theme);
        }
    }

    fn render_ops(&self, frame: &mut Frame, area: Rect, theme: &Theme) {
        let filtered = self.filtered_commands();
        let mut lines = Vec::new();
        for (i, cmd) in filtered.iter().enumerate() {
            let active = i == self.selected_op;
            let st = if active {
                theme.selected_row()
            } else {
                Style::default()
            };
            let glyph = if cmd.mutating { "×" } else { "○" };
            let glyph_col = if cmd.mutating { theme.warn } else { theme.ok };
            let resolved = cmd.resolve(
                &self.cfg.defaults.flake_ref,
                &self.active_host,
                Some(&self.active_spec),
            );
            lines.push(Line::from(vec![
                Span::styled(format!(" {glyph} "), st.fg(glyph_col)),
                Span::styled(format!("{:<14}", cmd.id), st.fg(theme.accent)),
                Span::styled(format!("{:<12}", cmd.group), st.fg(theme.info)),
                Span::styled(&cmd.label, st.fg(theme.fg).add_modifier(Modifier::BOLD)),
            ]));
            lines.push(Line::from(vec![
                Span::styled(
                    if i + 1 < filtered.len() {
                        " │   "
                    } else {
                        "     "
                    },
                    st.fg(theme.dim),
                ),
                Span::styled(resolved, st.fg(theme.dim)),
            ]));
        }
        if filtered.is_empty() {
            lines.push(Line::from(Span::styled(
                "  (no commands match filter)",
                Style::default().fg(theme.dim),
            )));
        }
        let vh = area.height.max(1);
        let total_lines = (filtered.len() * 2) as u16;
        let selected_line = (self.selected_op * 2) as u16;
        let scroll_y = if selected_line.saturating_add(2) > vh {
            selected_line
                .saturating_add(2)
                .saturating_sub(vh)
                .min(total_lines.saturating_sub(vh))
        } else {
            0
        };
        frame.render_widget(Paragraph::new(lines).scroll((scroll_y, 0)), area);
    }

    fn render_hosts(&self, frame: &mut Frame, area: Rect, theme: &Theme) {
        let mut lines = vec![Line::from("")];
        for (i, host) in self.hosts.iter().enumerate() {
            let active = i == self.selected_host;
            let is_target = host.name == self.active_host;
            let st = if active {
                theme.selected_row()
            } else {
                Style::default()
            };
            lines.push(Line::from(vec![
                Span::styled(
                    if is_target { " ◆ " } else { " ○ " },
                    st.fg(if is_target { theme.ok } else { theme.dim }),
                ),
                Span::styled(
                    format!("{:<14}", host.name),
                    st.fg(theme.fg).add_modifier(Modifier::BOLD),
                ),
                Span::styled(format!("{:<16}", host.system), st.fg(theme.info)),
                Span::styled(format!("{:<8}", host.state_version), st.fg(theme.accent)),
                Span::styled(host.flags.join(" · "), st.fg(theme.dim)),
            ]));
        }
        let vh = area.height.max(1);
        let selected_line = (self.selected_host + 1) as u16;
        let total_lines = (self.hosts.len() + 1) as u16;
        let scroll_y = if selected_line.saturating_add(1) > vh {
            selected_line
                .saturating_add(1)
                .saturating_sub(vh)
                .min(total_lines.saturating_sub(vh))
        } else {
            0
        };
        frame.render_widget(Paragraph::new(lines).scroll((scroll_y, 0)), area);
    }

    fn render_specs(&self, frame: &mut Frame, area: Rect, theme: &Theme) {
        let mut lines = vec![Line::from(Span::styled(
            " pick active NixOS specialisation (enter selects, switch-spec activates):",
            Style::default().fg(theme.dim),
        ))];
        for (i, spec) in self.specs.iter().enumerate() {
            let active = i == self.selected_spec;
            let is_target = spec.name == self.active_spec;
            let st = if active {
                theme.selected_row()
            } else {
                Style::default()
            };
            let state_label = if spec.built { "built" } else { "declared" };
            let state_col = if spec.built { theme.ok } else { theme.warn };
            lines.push(Line::from(vec![
                Span::styled(
                    if is_target { " ◆ " } else { " ○ " },
                    st.fg(if is_target { theme.ok } else { theme.dim }),
                ),
                Span::styled(
                    format!("{:<14}", spec.name),
                    st.fg(theme.fg).add_modifier(Modifier::BOLD),
                ),
                Span::styled(format!("{:<10}", state_label), st.fg(state_col)),
                Span::styled(&spec.source, st.fg(theme.dim)),
            ]));
        }
        let vh = area.height.max(1);
        let selected_line = (self.selected_spec + 1) as u16;
        let total_lines = (self.specs.len() + 1) as u16;
        let scroll_y = if selected_line.saturating_add(1) > vh {
            selected_line
                .saturating_add(1)
                .saturating_sub(vh)
                .min(total_lines.saturating_sub(vh))
        } else {
            0
        };
        frame.render_widget(Paragraph::new(lines).scroll((scroll_y, 0)), area);
    }

    fn render_guides(&self, frame: &mut Frame, area: Rect, theme: &Theme) {
        let keys: Vec<(&String, &String)> = self.cfg.guides.iter().collect();
        let Some((topic, rel_path)) = keys.get(self.selected_guide) else {
            return;
        };
        let full_path = self.repo_root.join(rel_path);
        let content = fs::read_to_string(&full_path).unwrap_or_else(|_| {
            format!(
                "Unable to read {} (set defaults.repo_root in config.toml).",
                full_path.display()
            )
        });
        let title = Line::from(vec![
            Span::styled(" guide: ", Style::default().fg(theme.dim)),
            Span::styled(
                topic.as_str(),
                Style::default()
                    .fg(theme.accent)
                    .add_modifier(Modifier::BOLD),
            ),
            Span::styled(format!("  ({rel_path})"), Style::default().fg(theme.dim)),
        ]);
        let [hdr, body] = Layout::vertical([Constraint::Length(1), Constraint::Min(0)]).areas(area);
        frame.render_widget(Paragraph::new(title), hdr);
        let md_lines = render_markdown_lines(&content, theme);
        frame.render_widget(
            Paragraph::new(md_lines)
                .wrap(Wrap { trim: false })
                .scroll((self.guide_scroll, 0)),
            body,
        );
    }

    fn render_doctor(&self, frame: &mut Frame, area: Rect, theme: &Theme) {
        let lines: Vec<Line> = self
            .checks
            .iter()
            .map(|c| {
                let (tag, col) = match c.status {
                    "ok" => ("ok  ", theme.ok),
                    "warn" => ("warn", theme.warn),
                    _ => ("miss", theme.err),
                };
                Line::from(vec![
                    Span::styled(format!(" [{tag}] "), Style::default().fg(col)),
                    Span::styled(format!("{:<20}", c.name), Style::default().fg(theme.fg)),
                    Span::styled(&c.detail, Style::default().fg(theme.dim)),
                ])
            })
            .collect();
        frame.render_widget(Paragraph::new(lines).wrap(Wrap { trim: false }), area);
    }

    fn render_footer(&self, frame: &mut Frame, area: Rect, theme: &Theme) {
        let (chip_text, chip_bg) = if !self.has_nix {
            ("no nix", theme.warn)
        } else {
            match self.view {
                ActiveView::Ops => ("ready", theme.accent),
                ActiveView::Hosts => ("hosts", theme.info),
                ActiveView::Specs => ("specs", theme.ok),
                ActiveView::Guides => ("guides", theme.ok),
                ActiveView::Doctor => ("doctor", theme.ok),
            }
        };

        let line = if self.filtering {
            Line::from(vec![
                Span::styled(" filter ", theme.chip_style(theme.info)),
                Span::raw(" /"),
                Span::styled(&self.filter, Style::default().fg(theme.fg)),
            ])
        } else if let Some(msg) = self.active_status() {
            Line::from(vec![
                Span::styled(format!(" {chip_text} "), theme.chip_style(chip_bg)),
                Span::raw(" "),
                Span::styled(msg, Style::default().fg(theme.fg)),
            ])
        } else {
            let hints: &[(&str, &str)] = if self.view == ActiveView::Guides {
                &[
                    ("←→", "topic"),
                    ("↑↓", "scroll"),
                    ("o", "reader"),
                    ("e", "edit"),
                    ("tab", "view"),
                    ("?", "help"),
                ]
            } else {
                &[
                    ("↑↓", "move"),
                    ("enter", "run"),
                    ("/", "filter"),
                    ("h", "host"),
                    ("p", "spec"),
                    ("?", "help"),
                ]
            };
            theme.key_hint_bar(chip_text, chip_bg, hints)
        };
        frame.render_widget(Paragraph::new(line), area);
    }

    fn render_confirm(&self, frame: &mut Frame, cmd: &CommandDef, theme: &Theme) {
        let area = centered_rect(64, 7, frame.area());
        frame.render_widget(Clear, area);
        let resolved = cmd.resolve(
            &self.cfg.defaults.flake_ref,
            &self.active_host,
            Some(&self.active_spec),
        );
        let lines = vec![
            Line::from(Span::styled(
                format!(" confirm mutating action: {}", cmd.label),
                Style::default().fg(theme.warn).add_modifier(Modifier::BOLD),
            )),
            Line::from(""),
            Line::from(format!("  $ {resolved}")),
            Line::from(""),
            Line::from(Span::styled(
                "  y / enter execute · any other key cancel",
                Style::default().fg(theme.dim),
            )),
        ];
        frame.render_widget(
            Paragraph::new(lines)
                .wrap(Wrap { trim: false })
                .style(Style::default().bg(theme.row_highlight).fg(theme.fg)),
            area,
        );
    }

    fn render_help(&self, frame: &mut Frame, theme: &Theme) {
        let area = centered_rect(58, 12, frame.area());
        frame.render_widget(Clear, area);
        let lines = vec![
            Line::from(Span::styled(
                " nick keybindings",
                Style::default()
                    .fg(theme.accent)
                    .add_modifier(Modifier::BOLD),
            )),
            Line::from(""),
            Line::from("  1/2/3/4/5 or Tab ops / hosts / specs / guides / doctor"),
            Line::from("  ↑/↓ or j/k       move selection / scroll guide"),
            Line::from("  ←/→ or h/l       switch guide topic"),
            Line::from("  o / enter        open guide in leaf/glow/bat"),
            Line::from("  e                open editor on repo (or guide)"),
            Line::from("  / / h / p        filter / cycle host / cycle spec"),
            Line::from("  s / t            save TOML config / cycle theme"),
            Line::from("  enter / r / q    run / reload / quit"),
        ];
        frame.render_widget(
            Paragraph::new(lines)
                .wrap(Wrap { trim: false })
                .style(Style::default().bg(theme.row_highlight).fg(theme.fg)),
            area,
        );
    }
}

fn render_markdown_lines(content: &str, theme: &Theme) -> Vec<Line<'static>> {
    let mut out = Vec::new();
    let mut in_code = false;

    for raw in content.lines() {
        let trimmed = raw.trim_start();
        if trimmed.starts_with("```") {
            in_code = !in_code;
            out.push(Line::from(Span::styled(
                "  ────────────────────────",
                Style::default().fg(theme.dim),
            )));
            continue;
        }
        if in_code {
            out.push(Line::from(vec![
                Span::styled("  │ ", Style::default().fg(theme.dim)),
                Span::styled(raw.to_string(), Style::default().fg(theme.info)),
            ]));
            continue;
        }
        if trimmed == "---" || trimmed == "***" {
            out.push(Line::from(Span::styled(
                "────────────────────────────────",
                Style::default().fg(theme.dim),
            )));
            continue;
        }
        if let Some(h) = trimmed.strip_prefix("# ") {
            out.push(Line::from(Span::styled(
                h.to_string(),
                Style::default()
                    .fg(theme.accent)
                    .add_modifier(Modifier::BOLD),
            )));
            continue;
        }
        if let Some(h) = trimmed.strip_prefix("## ") {
            out.push(Line::from(Span::styled(
                h.to_string(),
                Style::default().fg(theme.info).add_modifier(Modifier::BOLD),
            )));
            continue;
        }
        if let Some(h) = trimmed.strip_prefix("### ") {
            out.push(Line::from(Span::styled(
                h.to_string(),
                Style::default().fg(theme.ok).add_modifier(Modifier::BOLD),
            )));
            continue;
        }
        if let Some(q) = trimmed.strip_prefix("> ") {
            let mut spans = vec![Span::styled("│ ", Style::default().fg(theme.dim))];
            spans.extend(parse_inline_md(q, theme, Style::default().fg(theme.dim)));
            out.push(Line::from(spans));
            continue;
        }
        if let Some(item) = trimmed
            .strip_prefix("- ")
            .or_else(|| trimmed.strip_prefix("* "))
        {
            let indent = raw.len().saturating_sub(trimmed.len());
            let mut spans = vec![
                Span::raw(" ".repeat(indent)),
                Span::styled("• ", Style::default().fg(theme.accent)),
            ];
            spans.extend(parse_inline_md(item, theme, Style::default().fg(theme.fg)));
            out.push(Line::from(spans));
            continue;
        }
        out.push(Line::from(parse_inline_md(
            raw,
            theme,
            Style::default().fg(theme.fg),
        )));
    }
    out
}

fn parse_inline_md(input: &str, theme: &Theme, base: Style) -> Vec<Span<'static>> {
    let mut spans = Vec::new();
    let mut buf = String::new();
    let mut rest = input;

    while !rest.is_empty() {
        if let Some(after_tick) = rest.strip_prefix('`')
            && let Some(end) = after_tick.find('`')
        {
            if !buf.is_empty() {
                spans.push(Span::styled(std::mem::take(&mut buf), base));
            }
            spans.push(Span::styled(
                after_tick[..end].to_string(),
                Style::default().fg(theme.info),
            ));
            rest = &after_tick[end + 1..];
            continue;
        }
        if let Some(after_bold) = rest.strip_prefix("**")
            && let Some(end) = after_bold.find("**")
        {
            if !buf.is_empty() {
                spans.push(Span::styled(std::mem::take(&mut buf), base));
            }
            spans.push(Span::styled(
                after_bold[..end].to_string(),
                base.add_modifier(Modifier::BOLD),
            ));
            rest = &after_bold[end + 2..];
            continue;
        }
        if let Some(ch) = rest.chars().next() {
            buf.push(ch);
            rest = &rest[ch.len_utf8()..];
        }
    }
    if !buf.is_empty() {
        spans.push(Span::styled(buf, base));
    }
    spans
}

fn render_too_small(frame: &mut Frame, area: Rect, theme: &Theme) {
    let msg = Paragraph::new(vec![
        Line::from(Span::styled(
            "terminal too small",
            Style::default().fg(theme.warn).add_modifier(Modifier::BOLD),
        )),
        Line::from(Span::styled(
            format!(
                "{}x{} (min {}x{})",
                area.width, area.height, MIN_COLS, MIN_ROWS
            ),
            Style::default().fg(theme.dim),
        )),
    ])
    .wrap(Wrap { trim: false });
    let box_area = centered_rect(28, 2, area);
    frame.render_widget(msg, box_area);
}

fn centered_rect(width: u16, height: u16, area: Rect) -> Rect {
    let w = width.min(area.width.saturating_sub(2)).max(1);
    let h = height.min(area.height.saturating_sub(2)).max(1);
    Rect {
        x: area.x + area.width.saturating_sub(w) / 2,
        y: area.y + area.height.saturating_sub(h) / 2,
        width: w,
        height: h,
    }
}
