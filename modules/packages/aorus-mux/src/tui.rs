use std::path::PathBuf;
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

use crate::config::AppConfig;
use crate::mux::{CmosStatus, GpuMode, MuxState, collect_state, reboot_now, write_mux_mode};
use crate::theme::Theme;

const MIN_COLS: u16 = 36;
const MIN_ROWS: u16 = 8;
const STATUS_TIMEOUT: Duration = Duration::from_secs(3);

pub struct MuxTui {
    cfg: AppConfig,
    cfg_path: PathBuf,
    state: MuxState,
    selected: usize,
    confirm_target: Option<GpuMode>,
    show_help: bool,
    show_debug: bool,
    status_msg: Option<(String, Instant)>,
}

impl MuxTui {
    pub fn new(cfg: AppConfig, cfg_path: PathBuf) -> Self {
        let state = collect_state(&cfg);
        let selected = usize::from(state.pending_gpu == GpuMode::Nvidia);
        Self {
            cfg,
            cfg_path,
            state,
            selected,
            confirm_target: None,
            show_help: false,
            show_debug: false,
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

    pub fn run(&mut self, terminal: &mut DefaultTerminal) -> Result<()> {
        loop {
            self.clear_expired_status();
            terminal.draw(|frame| self.render(frame))?;
            if event::poll(Duration::from_millis(250))?
                && let Event::Key(key) = event::read()?
                && key.kind == KeyEventKind::Press
                && self.handle_key(key.code, key.modifiers)
            {
                break;
            }
        }
        Ok(())
    }

    fn handle_key(&mut self, code: KeyCode, mods: KeyModifiers) -> bool {
        if let Some(target) = self.confirm_target {
            match code {
                KeyCode::Char('y') | KeyCode::Enter => {
                    self.confirm_target = None;
                    self.apply(target);
                }
                KeyCode::Char('n') | KeyCode::Esc | KeyCode::Char('q') => {
                    self.confirm_target = None;
                    self.set_status("cancelled");
                }
                _ => {}
            }
            return false;
        }

        if self.show_help {
            if matches!(code, KeyCode::Esc | KeyCode::Char('?') | KeyCode::Char('q')) {
                self.show_help = false;
            }
            return false;
        }

        if self.show_debug && matches!(code, KeyCode::Esc | KeyCode::Char('q')) {
            self.show_debug = false;
            return false;
        }

        match code {
            KeyCode::Char('q') => return true,
            KeyCode::Char('c') if mods.contains(KeyModifiers::CONTROL) => return true,
            KeyCode::Char('?') => self.show_help = true,
            KeyCode::Char('d') => self.show_debug = !self.show_debug,
            KeyCode::Down | KeyCode::Char('j') | KeyCode::Up | KeyCode::Char('k') => {
                self.selected = 1 - self.selected;
            }
            KeyCode::Char('r') => {
                self.state = collect_state(&self.cfg);
                self.set_status("refreshed MUX state");
            }
            KeyCode::Char('p') => {
                self.cfg.mux.reboot_policy = self.cfg.mux.reboot_policy.next();
                self.set_status(format!(
                    "reboot policy: {}",
                    self.cfg.mux.reboot_policy.label()
                ));
            }
            KeyCode::Char('s') => match self.cfg.save_atomic(&self.cfg_path) {
                Ok(()) => self.set_status(format!("saved {}", self.cfg_path.display())),
                Err(e) => self.set_status(format!("save failed: {e}")),
            },
            KeyCode::Char('t') => {
                self.cfg.theme.preset = self.cfg.theme.preset.next();
                self.set_status(format!("theme: {}", self.cfg.theme.preset.label()));
            }
            KeyCode::Enter => {
                let target = if self.selected == 0 {
                    GpuMode::Intel
                } else {
                    GpuMode::Nvidia
                };
                if self.cfg.mux.confirm_switch {
                    self.confirm_target = Some(target);
                } else {
                    self.apply(target);
                }
            }
            _ => {}
        }
        false
    }

    fn apply(&mut self, target: GpuMode) {
        match write_mux_mode(&self.cfg, target) {
            Ok(()) => {
                self.state = collect_state(&self.cfg);
                self.set_status(format!(
                    "CMOS set to {} — perform a reboot (not shutdown) to apply",
                    target.as_str()
                ));
                if matches!(
                    self.cfg.mux.reboot_policy,
                    crate::config::RebootPolicy::Auto
                ) {
                    let _ = reboot_now();
                }
            }
            Err(e) => self.set_status(format!("error: {e}")),
        }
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

        let cmos_display = match self.state.cmos_status {
            CmosStatus::Ok => self.state.cmos_hex.as_str(),
            CmosStatus::Unavailable => "unavailable",
            CmosStatus::LockError => "lock_err",
            CmosStatus::AcpiError => "acpi_err",
        };

        let header = Line::from(vec![
            Span::styled("mux: ", Style::default().fg(theme.dim)),
            Span::styled("AORUS 15P KC", Style::default().fg(theme.ok)),
            Span::styled(" · booted ", Style::default().fg(theme.dim)),
            Span::styled(
                self.state.booted_gpu.as_str(),
                Style::default().fg(theme.info),
            ),
            Span::styled(" · cmos ", Style::default().fg(theme.dim)),
            Span::styled(cmos_display, Style::default().fg(theme.accent)),
            Span::styled(" · reboot ", Style::default().fg(theme.dim)),
            Span::styled(
                self.cfg.mux.reboot_policy.label(),
                Style::default().fg(theme.fg),
            ),
        ]);
        frame.render_widget(Paragraph::new(header), top);

        let entries = [
            (
                GpuMode::Intel,
                "0x00",
                &self.cfg.labels.intel,
                "MSHybrid · lower idle power",
            ),
            (
                GpuMode::Nvidia,
                "0x01",
                &self.cfg.labels.nvidia,
                "Direct dGPU · external display / max fps",
            ),
        ];

        let mut lines = vec![Line::from("")];
        for (i, (mode, hex, label, desc)) in entries.iter().enumerate() {
            let active = i == self.selected;
            let is_booted = self.state.booted_gpu == *mode;
            let is_pending = self.state.pending_gpu == *mode;
            let st = if active {
                theme.selected_row()
            } else {
                Style::default()
            };
            let glyph = if is_booted {
                "◆"
            } else if is_pending {
                "◇"
            } else {
                "○"
            };
            let glyph_color = if is_booted {
                theme.ok
            } else if is_pending {
                theme.warn
            } else {
                theme.dim
            };
            let tag = match (is_booted, is_pending) {
                (true, true) => "  active · synced",
                (true, false) => "  booted",
                (false, true) => "  pending reboot",
                _ => "",
            };
            lines.push(Line::from(vec![
                Span::styled(format!(" {glyph} "), st.fg(glyph_color)),
                Span::styled(format!("{hex} "), st.fg(theme.accent)),
                Span::styled(
                    (*label).clone(),
                    st.fg(theme.fg).add_modifier(Modifier::BOLD),
                ),
                Span::styled(
                    tag,
                    st.fg(if is_pending && !is_booted {
                        theme.warn
                    } else {
                        theme.ok
                    }),
                ),
            ]));
            lines.push(Line::from(vec![
                Span::styled(if i == 0 { " │   " } else { "     " }, st.fg(theme.dim)),
                Span::styled(*desc, st.fg(theme.dim)),
            ]));
        }

        lines.push(Line::from(""));
        lines.push(Line::from(Span::styled(
            format!(" {}", self.state.booted_report.summary_line()),
            Style::default().fg(theme.dim),
        )));

        if self.state.reboot_required {
            lines.push(Line::from(Span::styled(
                " ! pending CMOS differs from booted GPU — reboot (not power off) to apply",
                Style::default().fg(theme.warn),
            )));
        }
        frame.render_widget(Paragraph::new(lines).wrap(Wrap { trim: false }), body);

        let (chip_text, chip_bg) = if self.state.reboot_required {
            ("reboot req", theme.warn)
        } else if !self.state.acpi_available {
            ("no acpi", theme.err)
        } else if self.state.cmos_status != CmosStatus::Ok {
            ("cmos err", theme.err)
        } else {
            ("synced", theme.ok)
        };

        let footer = if let Some(msg) = self.active_status() {
            Line::from(vec![
                Span::styled(format!(" {chip_text} "), theme.chip_style(chip_bg)),
                Span::raw(" "),
                Span::styled(msg, Style::default().fg(theme.fg)),
            ])
        } else {
            theme.key_hint_bar(
                chip_text,
                chip_bg,
                &[
                    ("↑↓", "select"),
                    ("enter", "switch"),
                    ("d", "debug"),
                    ("p", "policy"),
                    ("s", "save"),
                    ("r", "refresh"),
                    ("?", "help"),
                ],
            )
        };
        frame.render_widget(Paragraph::new(footer), bottom);

        if let Some(target) = self.confirm_target {
            self.render_confirm(frame, target, &theme);
        } else if self.show_help {
            self.render_help(frame, &theme);
        } else if self.show_debug {
            self.render_debug(frame, &theme);
        }
    }

    fn render_confirm(&self, frame: &mut Frame, target: GpuMode, theme: &Theme) {
        let area = centered_rect(54, 6, frame.area());
        frame.render_widget(Clear, area);
        let label = match target {
            GpuMode::Intel => &self.cfg.labels.intel,
            GpuMode::Nvidia => &self.cfg.labels.nvidia,
            GpuMode::HybridActive => "hybrid-active",
            GpuMode::Unknown => "unknown",
        };
        let lines = vec![
            Line::from(Span::styled(
                " confirm GPU MUX switch",
                Style::default().fg(theme.warn).add_modifier(Modifier::BOLD),
            )),
            Line::from(""),
            Line::from(format!("  write CMOS mode for: {label}")),
            Line::from(Span::styled(
                "  y / enter confirm · n / esc cancel",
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

    fn render_debug(&self, frame: &mut Frame, theme: &Theme) {
        let area = centered_rect(82, 18, frame.area());
        frame.render_widget(Clear, area);
        let dump = self.state.booted_report.debug_dump();
        let mut lines: Vec<Line> = dump.lines().map(|l| Line::from(format!(" {l}"))).collect();
        lines.push(Line::from(Span::styled(
            " esc / d / q to close",
            Style::default().fg(theme.dim),
        )));
        frame.render_widget(
            Paragraph::new(lines)
                .wrap(Wrap { trim: false })
                .style(Style::default().bg(theme.row_highlight).fg(theme.fg)),
            area,
        );
    }

    fn render_help(&self, frame: &mut Frame, theme: &Theme) {
        let area = centered_rect(50, 10, frame.area());
        frame.render_widget(Clear, area);
        let lines = vec![
            Line::from(Span::styled(
                " aorus-mux keybindings",
                Style::default()
                    .fg(theme.accent)
                    .add_modifier(Modifier::BOLD),
            )),
            Line::from(""),
            Line::from("  ↑/↓ or j/k   select Intel / NVIDIA"),
            Line::from("  enter        switch CMOS GPU routing"),
            Line::from("  d            toggle PCI/DRM debug dump"),
            Line::from("  p            cycle reboot policy (prompt/auto/never)"),
            Line::from("  s / t        save TOML config / cycle theme preset"),
            Line::from("  r / q        refresh / quit"),
        ];
        frame.render_widget(
            Paragraph::new(lines)
                .wrap(Wrap { trim: false })
                .style(Style::default().bg(theme.row_highlight).fg(theme.fg)),
            area,
        );
    }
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
