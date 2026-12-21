use std::collections::VecDeque;
use std::path::PathBuf;
use std::time::{Duration, Instant};

use anyhow::Result;
use crossterm::event::{self, Event, KeyCode, KeyEventKind, KeyModifiers};
use ratatui::{
    DefaultTerminal, Frame,
    layout::{Constraint, Layout, Rect},
    style::{Modifier, Style},
    symbols,
    text::{Line, Span},
    widgets::{Axis, Chart, Clear, Dataset, GraphType, Paragraph, Wrap},
};

use crate::config::AppConfig;
use crate::sysfs::{
    HealthLevel, StatusSnapshot, apply_fan_mode, mode_name, read_curve_points, write_curve_points,
    write_sysfs_u8,
};
use crate::theme::Theme;

const MIN_COLS: u16 = 46;
const MIN_ROWS: u16 = 10;
const STATUS_TIMEOUT: Duration = Duration::from_secs(2);

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum ActiveView {
    Monitor,
    Curves,
    Power,
    Config,
}

impl ActiveView {
    fn from_name(name: &str) -> Self {
        match name.to_ascii_lowercase().as_str() {
            "curves" => Self::Curves,
            "power" => Self::Power,
            "config" => Self::Config,
            _ => Self::Monitor,
        }
    }
}

pub struct FanTui {
    cfg: AppConfig,
    cfg_path: PathBuf,
    view: ActiveView,
    snapshot: StatusSnapshot,
    cpu_hist: VecDeque<f64>,
    gpu_hist: VecDeque<f64>,
    pch_hist: VecDeque<f64>,
    ssd_hist: VecDeque<f64>,
    cpu_fan_hist: VecDeque<f64>,
    gpu_fan_hist: VecDeque<f64>,
    curve_points: Vec<[u8; 2]>,
    preset_idx: usize,
    selected_curve_row: usize,
    selected_power_row: usize,
    selected_config_row: usize,
    show_help: bool,
    status_msg: Option<(String, Instant)>,
    last_tick: Instant,
}

impl FanTui {
    pub fn new(cfg: AppConfig, cfg_path: PathBuf) -> Self {
        let view = ActiveView::from_name(&cfg.monitor.default_view);
        let snapshot = StatusSnapshot::collect(&cfg.thresholds);
        let live_curve = read_curve_points();
        let curve_points = if live_curve.len() == 15 {
            live_curve
        } else {
            cfg.curves
                .first()
                .map(|c| c.points.clone())
                .unwrap_or_default()
        };

        let mut app = Self {
            cfg,
            cfg_path,
            view,
            snapshot,
            cpu_hist: VecDeque::new(),
            gpu_hist: VecDeque::new(),
            pch_hist: VecDeque::new(),
            ssd_hist: VecDeque::new(),
            cpu_fan_hist: VecDeque::new(),
            gpu_fan_hist: VecDeque::new(),
            curve_points,
            preset_idx: 0,
            selected_curve_row: 0,
            selected_power_row: 0,
            selected_config_row: 0,
            show_help: false,
            status_msg: None,
            last_tick: Instant::now(),
        };
        app.push_sample();
        app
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

    fn push_sample(&mut self) {
        let cap = self.cfg.monitor.history_points;
        if let Some(v) = self.snapshot.cpu_temp_c {
            push_bounded(&mut self.cpu_hist, v, cap);
        }
        if let Some(v) = self.snapshot.gpu_temp_c {
            push_bounded(&mut self.gpu_hist, v, cap);
        }
        if let Some(ref pch) = self.snapshot.pch {
            push_bounded(&mut self.pch_hist, pch.temp_c, cap);
        }
        if let Some(ref ssd) = self.snapshot.ssd {
            push_bounded(&mut self.ssd_hist, ssd.temp_c, cap);
        }
        if let Some(pwm) = self.snapshot.cpu_pwm {
            let duty_pct = (pwm as f64 / 255.0) * 100.0;
            push_bounded(&mut self.cpu_fan_hist, 25.0 + duty_pct * 0.75, cap);
        }
        if let Some(pwm) = self.snapshot.gpu_pwm {
            let duty_pct = (pwm as f64 / 255.0) * 100.0;
            push_bounded(&mut self.gpu_fan_hist, 25.0 + duty_pct * 0.75, cap);
        }
    }

    fn refresh(&mut self) {
        self.snapshot = StatusSnapshot::collect(&self.cfg.thresholds);
        self.push_sample();
        self.last_tick = Instant::now();
    }

    pub fn run(&mut self, terminal: &mut DefaultTerminal) -> Result<()> {
        loop {
            self.clear_expired_status();
            terminal.draw(|frame| self.render(frame))?;

            let poll_dur = Duration::from_millis(self.cfg.monitor.poll_ms);
            let mut remaining = poll_dur.saturating_sub(self.last_tick.elapsed());
            if let Some((_, expires_at)) = &self.status_msg {
                let status_rem = expires_at.saturating_duration_since(Instant::now());
                remaining = remaining.min(status_rem);
            }
            if event::poll(remaining)?
                && let Event::Key(key) = event::read()?
                && key.kind == KeyEventKind::Press
                && self.handle_key(key.code, key.modifiers)
            {
                break;
            }

            if self.last_tick.elapsed() >= poll_dur {
                self.refresh();
            }
        }
        Ok(())
    }

    fn handle_key(&mut self, code: KeyCode, mods: KeyModifiers) -> bool {
        if self.show_help {
            if matches!(code, KeyCode::Esc | KeyCode::Char('?') | KeyCode::Char('q')) {
                self.show_help = false;
            }
            return false;
        }

        match code {
            KeyCode::Char('q') => return true,
            KeyCode::Char('c') if mods.contains(KeyModifiers::CONTROL) => return true,
            KeyCode::Char('?') => self.show_help = true,
            KeyCode::Char('r') => {
                self.refresh();
                self.set_status("refreshed sensors");
            }
            KeyCode::Char('t') => {
                self.cfg.theme.preset = self.cfg.theme.preset.next();
                self.set_status(format!("theme: {}", self.cfg.theme.preset.label()));
            }
            KeyCode::Char('1') => self.view = ActiveView::Monitor,
            KeyCode::Char('2') | KeyCode::Char('c') => self.view = ActiveView::Curves,
            KeyCode::Char('3') | KeyCode::Char('p') if self.view != ActiveView::Curves => {
                self.view = ActiveView::Power;
            }
            KeyCode::Char('4') | KeyCode::Char('s') if self.view != ActiveView::Config => {
                self.view = ActiveView::Config;
            }
            KeyCode::Tab => {
                self.view = match self.view {
                    ActiveView::Monitor => ActiveView::Curves,
                    ActiveView::Curves => ActiveView::Power,
                    ActiveView::Power => ActiveView::Config,
                    ActiveView::Config => ActiveView::Monitor,
                };
            }
            _ => match self.view {
                ActiveView::Monitor => self.handle_monitor_key(code, mods),
                ActiveView::Curves => self.handle_curves_key(code, mods),
                ActiveView::Power => self.handle_power_key(code),
                ActiveView::Config => self.handle_config_key(code),
            },
        }
        false
    }

    fn handle_monitor_key(&mut self, code: KeyCode, mods: KeyModifiers) {
        match code {
            KeyCode::Char('M') => self.cycle_fan_mode(false),
            KeyCode::Char('m') => self.cycle_fan_mode(!mods.contains(KeyModifiers::SHIFT)),
            KeyCode::Right | KeyCode::Char('l') | KeyCode::Char('+') | KeyCode::Char('=') => {
                let step = if mods.contains(KeyModifiers::SHIFT) {
                    1
                } else {
                    5
                };
                self.adjust_monitor_speed(step as i16);
            }
            KeyCode::Left | KeyCode::Char('h') | KeyCode::Char('-') => {
                let step = if mods.contains(KeyModifiers::SHIFT) {
                    1
                } else {
                    5
                };
                self.adjust_monitor_speed(-(step as i16));
            }
            _ => {}
        }
    }

    fn cycle_fan_mode(&mut self, forward: bool) {
        if !self.snapshot.driver_available {
            self.set_status("no acpi/EC driver (/sys/devices/platform/aorus_laptop missing)");
            return;
        }
        let next = if forward {
            (self.snapshot.fan_mode + 1) % 6
        } else {
            (self.snapshot.fan_mode + 5) % 6
        };
        match apply_fan_mode(&self.cfg, next, None) {
            Ok(()) => {
                self.set_status(format!("fan mode -> {} [{next}]", mode_name(next)));
                self.refresh();
            }
            Err(e) => self.set_status(format!("error: {e}")),
        }
    }

    fn adjust_monitor_speed(&mut self, delta: i16) {
        if !self.snapshot.driver_available {
            self.set_status("no acpi/EC driver (/sys/devices/platform/aorus_laptop missing)");
            return;
        }
        if !matches!(self.snapshot.fan_mode, 4 | 5) {
            self.set_status("custom speed requires Auto [4] or Fixed [5] mode (press m)");
            return;
        }
        let next = (self.snapshot.custom_speed as i16 + delta).clamp(0, 229) as u8;
        match write_sysfs_u8("fan_custom_speed", next) {
            Ok(()) => {
                let pct = ((next as u32 * 100) / 229) as u8;
                self.set_status(format!("fan speed -> {next}/229 ({pct}%)"));
                self.refresh();
            }
            Err(e) => self.set_status(format!("error: {e}")),
        }
    }

    fn handle_curves_key(&mut self, code: KeyCode, mods: KeyModifiers) {
        if self.curve_points.is_empty() {
            return;
        }
        let max_row = self.curve_points.len().saturating_sub(1);
        match code {
            KeyCode::Down | KeyCode::Char('j') => {
                self.selected_curve_row = (self.selected_curve_row + 1).min(max_row);
            }
            KeyCode::Up | KeyCode::Char('k') => {
                self.selected_curve_row = self.selected_curve_row.saturating_sub(1);
            }
            KeyCode::Right | KeyCode::Char('l') if mods.contains(KeyModifiers::SHIFT) => {
                let pt = &mut self.curve_points[self.selected_curve_row];
                pt[0] = (pt[0] + 1).min(105);
            }
            KeyCode::Left | KeyCode::Char('h') if mods.contains(KeyModifiers::SHIFT) => {
                let pt = &mut self.curve_points[self.selected_curve_row];
                pt[0] = pt[0].saturating_sub(1).max(20);
            }
            KeyCode::Right | KeyCode::Char('l') => {
                let pt = &mut self.curve_points[self.selected_curve_row];
                pt[1] = pt[1].saturating_add(5);
            }
            KeyCode::Left | KeyCode::Char('h') => {
                let pt = &mut self.curve_points[self.selected_curve_row];
                pt[1] = pt[1].saturating_sub(5);
            }
            KeyCode::Char('p') if !self.cfg.curves.is_empty() => {
                self.preset_idx = (self.preset_idx + 1) % self.cfg.curves.len();
                let preset = &self.cfg.curves[self.preset_idx];
                self.curve_points = preset.points.clone();
                let name = preset.name.clone();
                self.set_status(format!("loaded preset '{name}'"));
            }
            KeyCode::Enter => {
                if !self.snapshot.driver_available {
                    self.set_status(
                        "no acpi/EC driver (/sys/devices/platform/aorus_laptop missing)",
                    );
                } else {
                    match write_curve_points(&self.curve_points) {
                        Ok(()) => self.set_status("applied 15-point curve to EC"),
                        Err(e) => self.set_status(format!("apply failed: {e}")),
                    }
                }
            }
            KeyCode::Char('s') => {
                if let Some(preset) = self.cfg.curves.get_mut(self.preset_idx) {
                    preset.points = self.curve_points.clone();
                }
                match self.cfg.save_atomic(&self.cfg_path) {
                    Ok(()) => self.set_status(format!("saved {}", self.cfg_path.display())),
                    Err(e) => self.set_status(format!("save failed: {e}")),
                }
            }
            _ => {}
        }
    }

    fn handle_power_key(&mut self, code: KeyCode) {
        const ROWS: usize = 4;
        match code {
            KeyCode::Down | KeyCode::Char('j') => {
                self.selected_power_row = (self.selected_power_row + 1) % ROWS;
            }
            KeyCode::Up | KeyCode::Char('k') => {
                self.selected_power_row = (self.selected_power_row + ROWS - 1) % ROWS;
            }
            KeyCode::Right | KeyCode::Char('l') | KeyCode::Enter
                if self.selected_power_row == 1 =>
            {
                let next = (self.snapshot.charge_limit + 5).min(100);
                self.apply_power_write("charge_limit", next);
            }
            KeyCode::Left | KeyCode::Char('h') if self.selected_power_row == 1 => {
                let next = self.snapshot.charge_limit.saturating_sub(5).max(50);
                self.apply_power_write("charge_limit", next);
            }
            KeyCode::Enter | KeyCode::Char(' ') => match self.selected_power_row {
                0 => self.apply_power_write(
                    "nv_thermal_target",
                    u8::from(!self.snapshot.thermal_target),
                ),
                2 => self.apply_power_write("gpu_boost", u8::from(!self.snapshot.gpu_boost)),
                3 => self
                    .apply_power_write("charge_mode", u8::from(!self.snapshot.charge_custom_mode)),
                _ => {}
            },
            _ => {}
        }
    }

    fn apply_power_write(&mut self, node: &str, val: u8) {
        if !self.snapshot.driver_available {
            self.set_status("no acpi/EC driver (/sys/devices/platform/aorus_laptop missing)");
            return;
        }
        match write_sysfs_u8(node, val) {
            Ok(()) => {
                self.set_status(format!("{node} -> {val}"));
                self.refresh();
            }
            Err(e) => self.set_status(format!("error: {e}")),
        }
    }

    fn handle_config_key(&mut self, code: KeyCode) {
        const ROWS: usize = 8;
        match code {
            KeyCode::Down | KeyCode::Char('j') => {
                self.selected_config_row = (self.selected_config_row + 1) % ROWS;
            }
            KeyCode::Up | KeyCode::Char('k') => {
                self.selected_config_row = (self.selected_config_row + ROWS - 1) % ROWS;
            }
            KeyCode::Right | KeyCode::Char('l') => self.adjust_config_row(true),
            KeyCode::Left | KeyCode::Char('h') => self.adjust_config_row(false),
            KeyCode::Char('s') | KeyCode::Enter => match self.cfg.save_atomic(&self.cfg_path) {
                Ok(()) => self.set_status(format!("saved {}", self.cfg_path.display())),
                Err(e) => self.set_status(format!("save failed: {e}")),
            },
            _ => {}
        }
    }

    fn adjust_config_row(&mut self, inc: bool) {
        match self.selected_config_row {
            0 => {
                let d = 250u64;
                self.cfg.monitor.poll_ms = if inc {
                    (self.cfg.monitor.poll_ms + d).min(5000)
                } else {
                    self.cfg.monitor.poll_ms.saturating_sub(d).max(250)
                };
            }
            1 => {
                self.cfg.thresholds.pch_warn_c = if inc {
                    (self.cfg.thresholds.pch_warn_c + 1.0).min(90.0)
                } else {
                    (self.cfg.thresholds.pch_warn_c - 1.0).max(45.0)
                };
            }
            2 => {
                self.cfg.thresholds.pch_hot_c = if inc {
                    (self.cfg.thresholds.pch_hot_c + 1.0).min(100.0)
                } else {
                    (self.cfg.thresholds.pch_hot_c - 1.0).max(self.cfg.thresholds.pch_warn_c + 2.0)
                };
            }
            3 => {
                self.cfg.thresholds.ssd_warn_c = if inc {
                    (self.cfg.thresholds.ssd_warn_c + 1.0).min(85.0)
                } else {
                    (self.cfg.thresholds.ssd_warn_c - 1.0).max(35.0)
                };
            }
            4 => {
                self.cfg.thresholds.ssd_hot_c = if inc {
                    (self.cfg.thresholds.ssd_hot_c + 1.0).min(95.0)
                } else {
                    (self.cfg.thresholds.ssd_hot_c - 1.0).max(self.cfg.thresholds.ssd_warn_c + 2.0)
                };
            }
            5 => {
                self.cfg.hotkey.mode = if inc {
                    (self.cfg.hotkey.mode + 1) % 6
                } else {
                    (self.cfg.hotkey.mode + 5) % 6
                };
            }
            6 => {
                self.cfg.hotkey.custom_speed = if inc {
                    (self.cfg.hotkey.custom_speed + 5).min(229)
                } else {
                    self.cfg.hotkey.custom_speed.saturating_sub(5)
                };
            }
            7 => {
                self.cfg.theme.preset = self.cfg.theme.preset.next();
            }
            _ => {}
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

        self.render_header(frame, top, &theme);

        match self.view {
            ActiveView::Monitor => self.render_monitor(frame, body, &theme),
            ActiveView::Curves => self.render_curves(frame, body, &theme),
            ActiveView::Power => self.render_power(frame, body, &theme),
            ActiveView::Config => self.render_config(frame, body, &theme),
        }

        self.render_footer(frame, bottom, &theme);

        if self.show_help {
            self.render_help(frame, &theme);
        }
    }

    fn render_header(&self, frame: &mut Frame, area: Rect, theme: &Theme) {
        let cpu = fmt_opt_temp(self.snapshot.cpu_temp_c);
        let gpu = fmt_opt_temp(self.snapshot.gpu_temp_c);
        let pch = self
            .snapshot
            .pch
            .as_ref()
            .map(|p| format!("{:.1}°C", p.temp_c))
            .unwrap_or_else(|| "N/A".into());
        let ssd = self
            .snapshot
            .ssd
            .as_ref()
            .map(|s| format!("{:.1}°C", s.temp_c))
            .unwrap_or_else(|| "N/A".into());
        let ssd_color = match self.snapshot.ssd.as_ref() {
            Some(s) if s.temp_c >= self.cfg.thresholds.ssd_hot_c => theme.err,
            Some(s) if s.temp_c >= self.cfg.thresholds.ssd_warn_c => theme.warn,
            _ => theme.ssd,
        };
        let ratio = self
            .snapshot
            .temp_fan_ratio
            .map(|r| format!("{r:.2}°C/%"))
            .unwrap_or_else(|| "—".into());

        let (mode_text, mode_col) = if self.snapshot.driver_available {
            let speed_suffix = if matches!(self.snapshot.fan_mode, 4 | 5) {
                let pct = ((self.snapshot.custom_speed as u32 * 100) / 229) as u8;
                format!(" ({pct}%)")
            } else {
                String::new()
            };
            (
                format!(
                    "{} [{}]{}",
                    self.snapshot.fan_mode_name, self.snapshot.fan_mode, speed_suffix
                ),
                theme.ok,
            )
        } else {
            ("no acpi".into(), theme.err)
        };
        let header = Line::from(vec![
            Span::styled("mode: ", Style::default().fg(theme.dim)),
            Span::styled(mode_text, Style::default().fg(mode_col)),
            Span::styled(" · cpu ", Style::default().fg(theme.dim)),
            Span::styled(cpu, Style::default().fg(theme.accent)),
            Span::styled(" · gpu ", Style::default().fg(theme.dim)),
            Span::styled(gpu, Style::default().fg(theme.info)),
            Span::styled(" · pch ", Style::default().fg(theme.dim)),
            Span::styled(
                pch,
                Style::default().fg(match self.snapshot.health {
                    HealthLevel::PchHigh => theme.err,
                    _ => theme.pch,
                }),
            ),
            Span::styled(" · ssd ", Style::default().fg(theme.dim)),
            Span::styled(ssd, Style::default().fg(ssd_color)),
            Span::styled(" · ", Style::default().fg(theme.dim)),
            Span::styled(ratio, Style::default().fg(theme.fg)),
        ]);
        frame.render_widget(Paragraph::new(header), area);
    }

    fn render_monitor(&self, frame: &mut Frame, area: Rect, theme: &Theme) {
        let show_chart = area.height >= 12;
        let (chart_area, metrics_area) = if show_chart {
            let gap = u16::from(area.height >= 14);
            let [c, _, m] = Layout::vertical([
                Constraint::Min(5),
                Constraint::Length(gap),
                Constraint::Length(5),
            ])
            .areas(area);
            (Some(c), m)
        } else {
            (None, area)
        };

        let cpu_data = to_xy(&self.cpu_hist);
        let gpu_data = to_xy(&self.gpu_hist);
        let pch_data = to_xy(&self.pch_hist);
        let ssd_data = to_xy(&self.ssd_hist);
        let cpu_fan_data = to_xy(&self.cpu_fan_hist);
        let gpu_fan_data = to_xy(&self.gpu_fan_hist);
        let warn_x = self.cfg.monitor.history_points.max(10) as f64;
        let pch_warn_line = [
            (0.0, self.cfg.thresholds.pch_warn_c),
            (warn_x, self.cfg.thresholds.pch_warn_c),
        ];

        let mut datasets = vec![
            Dataset::default()
                .name("pch warn")
                .marker(symbols::Marker::Braille)
                .graph_type(GraphType::Line)
                .style(Style::default().fg(theme.dim))
                .data(&pch_warn_line),
        ];
        if !cpu_fan_data.is_empty() {
            datasets.push(
                Dataset::default()
                    .name("cpu fan")
                    .marker(symbols::Marker::Braille)
                    .graph_type(GraphType::Area)
                    .fill_to_y(25.0)
                    .style(Style::default().fg(theme.accent))
                    .data(&cpu_fan_data),
            );
        }
        if !gpu_fan_data.is_empty() {
            datasets.push(
                Dataset::default()
                    .name("gpu fan")
                    .marker(symbols::Marker::Braille)
                    .graph_type(GraphType::Area)
                    .fill_to_y(25.0)
                    .style(Style::default().fg(theme.info))
                    .data(&gpu_fan_data),
            );
        }
        if !cpu_data.is_empty() {
            datasets.push(
                Dataset::default()
                    .name("cpu")
                    .marker(symbols::Marker::Braille)
                    .graph_type(GraphType::Line)
                    .style(Style::default().fg(theme.accent))
                    .data(&cpu_data),
            );
        }
        if !gpu_data.is_empty() {
            datasets.push(
                Dataset::default()
                    .name("gpu")
                    .marker(symbols::Marker::Braille)
                    .graph_type(GraphType::Line)
                    .style(Style::default().fg(theme.info))
                    .data(&gpu_data),
            );
        }
        if !pch_data.is_empty() {
            datasets.push(
                Dataset::default()
                    .name("pch")
                    .marker(symbols::Marker::Braille)
                    .graph_type(GraphType::Line)
                    .style(Style::default().fg(theme.pch))
                    .data(&pch_data),
            );
        }
        if !ssd_data.is_empty() {
            datasets.push(
                Dataset::default()
                    .name("ssd")
                    .marker(symbols::Marker::Braille)
                    .graph_type(GraphType::Line)
                    .style(Style::default().fg(theme.ssd))
                    .data(&ssd_data),
            );
        }

        let chart = Chart::new(datasets)
            .legend_position(None)
            .x_axis(
                Axis::default()
                    .bounds([0.0, warn_x])
                    .style(Style::default().fg(theme.dim))
                    .labels(vec![
                        Span::styled("old", Style::default().fg(theme.dim)),
                        Span::styled("now", Style::default().fg(theme.dim)),
                    ]),
            )
            .y_axis(
                Axis::default()
                    .bounds([25.0, 100.0])
                    .style(Style::default().fg(theme.dim))
                    .labels(vec![
                        Span::styled("25°", Style::default().fg(theme.dim)),
                        Span::styled("60°", Style::default().fg(theme.dim)),
                        Span::styled("100°", Style::default().fg(theme.dim)),
                    ]),
            );

        if let Some(c_area) = chart_area {
            frame.render_widget(chart, c_area);
        }

        let pch_src = self
            .snapshot
            .pch
            .as_ref()
            .map(|p| p.source.as_str())
            .unwrap_or("not detected");
        let ssd_summary = if self.snapshot.ssds.is_empty() {
            "not detected".into()
        } else {
            self.snapshot
                .ssds
                .iter()
                .map(|s| format!("{} {:.1}°c", s.source, s.temp_c))
                .collect::<Vec<_>>()
                .join(" · ")
        };
        let bar_w = (metrics_area.width as usize)
            .saturating_sub(42)
            .clamp(6, 18);

        let mut rows = vec![
            fan_bar_line(
                "cpu fan",
                self.snapshot.cpu_rpm,
                self.snapshot.cpu_pwm,
                &self.snapshot.cpu_pwm_mode,
                theme,
                theme.accent,
                bar_w,
            ),
            fan_bar_line(
                "gpu fan",
                self.snapshot.gpu_rpm,
                self.snapshot.gpu_pwm,
                &self.snapshot.gpu_pwm_mode,
                theme,
                theme.info,
                bar_w,
            ),
            Line::from(vec![
                Span::styled("○ ", Style::default().fg(theme.pch)),
                Span::styled("intel pch  ", Style::default().fg(theme.fg)),
                Span::styled(format!("sensor: {pch_src}"), Style::default().fg(theme.dim)),
                Span::styled(
                    format!(
                        "  warn {:.0}°c / hot {:.0}°c",
                        self.cfg.thresholds.pch_warn_c, self.cfg.thresholds.pch_hot_c
                    ),
                    Style::default().fg(theme.dim),
                ),
            ]),
            Line::from(vec![
                Span::styled("○ ", Style::default().fg(theme.ssd)),
                Span::styled("ssd temp   ", Style::default().fg(theme.fg)),
                Span::styled(
                    format!("sensor: {ssd_summary}"),
                    Style::default().fg(theme.dim),
                ),
                Span::styled(
                    format!(
                        "  warn {:.0}°c / hot {:.0}°c",
                        self.cfg.thresholds.ssd_warn_c, self.cfg.thresholds.ssd_hot_c
                    ),
                    Style::default().fg(theme.dim),
                ),
            ]),
            Line::from(vec![
                Span::styled("○ ", Style::default().fg(theme.ok)),
                Span::styled("policy     ", Style::default().fg(theme.fg)),
                Span::styled(
                    format!(
                        "thermal ~55°c {} · charge limit {}% · hotkey {} [{}]{}",
                        if self.snapshot.thermal_target {
                            "on"
                        } else {
                            "off"
                        },
                        self.snapshot.charge_limit,
                        mode_name(self.cfg.hotkey.mode),
                        self.cfg.hotkey.mode,
                        if matches!(self.snapshot.fan_mode, 4 | 5) {
                            format!(" · speed {}/229", self.snapshot.custom_speed)
                        } else {
                            String::new()
                        }
                    ),
                    Style::default().fg(theme.dim),
                ),
            ]),
        ];
        if !show_chart && metrics_area.height >= 7 {
            rows.push(Line::from(""));
            rows.push(Line::from(Span::styled(
                "  (expand height ≥ 12 rows for live chart)",
                Style::default().fg(theme.dim),
            )));
        }
        frame.render_widget(
            Paragraph::new(rows).wrap(Wrap { trim: false }),
            metrics_area,
        );
    }

    fn render_curves(&self, frame: &mut Frame, area: Rect, theme: &Theme) {
        let (chart_area, list_area) = if area.height >= 12 {
            let [c, _, l] = Layout::vertical([
                Constraint::Percentage(50),
                Constraint::Length(1),
                Constraint::Min(4),
            ])
            .areas(area);
            (Some(c), l)
        } else {
            (None, area)
        };

        let curve_xy: Vec<(f64, f64)> = self
            .curve_points
            .iter()
            .map(|&[t, s]| (t as f64, s as f64))
            .collect();
        let active_pt = self
            .curve_points
            .get(self.selected_curve_row)
            .map(|&[t, s]| vec![(t as f64, s as f64)])
            .unwrap_or_default();
        let preset_name = self
            .cfg
            .curves
            .get(self.preset_idx)
            .map(|c| c.name.as_str())
            .unwrap_or("live");

        if let Some(c_area) = chart_area {
            let chart = Chart::new(vec![
                Dataset::default()
                    .name(preset_name)
                    .marker(symbols::Marker::Braille)
                    .graph_type(GraphType::Line)
                    .style(Style::default().fg(theme.accent))
                    .data(&curve_xy),
                Dataset::default()
                    .name("selected")
                    .marker(symbols::Marker::Dot)
                    .graph_type(GraphType::Scatter)
                    .style(Style::default().fg(theme.warn))
                    .data(&active_pt),
            ])
            .legend_position(None)
            .x_axis(
                Axis::default()
                    .bounds([20.0, 105.0])
                    .style(Style::default().fg(theme.dim))
                    .labels(vec![
                        Span::styled("20°c", Style::default().fg(theme.dim)),
                        Span::styled("60°c", Style::default().fg(theme.dim)),
                        Span::styled("105°c", Style::default().fg(theme.dim)),
                    ]),
            )
            .y_axis(
                Axis::default()
                    .bounds([0.0, 255.0])
                    .style(Style::default().fg(theme.dim))
                    .labels(vec![
                        Span::styled("0%", Style::default().fg(theme.dim)),
                        Span::styled("50%", Style::default().fg(theme.dim)),
                        Span::styled("100%", Style::default().fg(theme.dim)),
                    ]),
            );
            frame.render_widget(chart, c_area);
        }

        let bar_w = (list_area.width as usize).saturating_sub(26).clamp(6, 16);
        let lines: Vec<Line> = self
            .curve_points
            .iter()
            .enumerate()
            .map(|(i, &[temp, spd])| {
                let pct = ((spd as u32 * 100) / 255) as usize;
                let filled = (pct * bar_w) / 100;
                let bar = format!("{}{}", "━".repeat(filled), "─".repeat(bar_w - filled));
                let marker = if i == self.selected_curve_row {
                    "▸"
                } else {
                    " "
                };
                let style = if i == self.selected_curve_row {
                    theme.selected_row()
                } else {
                    Style::default().fg(theme.fg)
                };
                Line::from(vec![
                    Span::styled(format!(" {marker} {i:02} "), style.fg(theme.accent)),
                    Span::styled(format!("{temp:3}°c  "), style.fg(theme.warn)),
                    Span::styled(format!("{spd:3}/255  "), style),
                    Span::styled(format!("{bar} {pct:3}%"), style.fg(theme.ok)),
                ])
            })
            .collect();
        let vh = list_area.height.max(1);
        let total = self.curve_points.len() as u16;
        let sel = self.selected_curve_row as u16;
        let scroll_y = if sel.saturating_add(1) > vh {
            sel.saturating_add(1)
                .saturating_sub(vh)
                .min(total.saturating_sub(vh))
        } else {
            0
        };
        frame.render_widget(Paragraph::new(lines).scroll((scroll_y, 0)), list_area);
    }

    fn render_power(&self, frame: &mut Frame, area: Rect, theme: &Theme) {
        let items = [
            (
                "nv_thermal_target",
                if self.snapshot.thermal_target {
                    "on (~55°c)"
                } else {
                    "off"
                }
                .to_string(),
                "caps GPU thermal target for quieter operation",
            ),
            (
                "charge_limit",
                format!("{}%", self.snapshot.charge_limit),
                "←/→ adjust threshold (50–100%)",
            ),
            (
                "gpu_boost",
                if self.snapshot.gpu_boost { "on" } else { "off" }.to_string(),
                "toggle EC GPU boost behavior",
            ),
            (
                "charge_mode",
                if self.snapshot.charge_custom_mode {
                    "custom"
                } else {
                    "normal"
                }
                .to_string(),
                "enable custom battery charge limit",
            ),
        ];

        let mut lines = Vec::new();
        for (i, (key, val, desc)) in items.iter().enumerate() {
            let active = i == self.selected_power_row;
            let row_style = if active {
                theme.selected_row()
            } else {
                Style::default()
            };
            lines.push(Line::from(vec![
                Span::styled(
                    if active { " ◆ " } else { " ○ " },
                    row_style.fg(theme.accent),
                ),
                Span::styled(format!("{key:<20}"), row_style.fg(theme.fg)),
                Span::styled(
                    format!("{val:<14}"),
                    row_style.fg(theme.ok).add_modifier(Modifier::BOLD),
                ),
                Span::styled(*desc, row_style.fg(theme.dim)),
            ]));
        }
        lines.push(Line::from(""));
        lines.push(Line::from(vec![
            Span::styled("   battery cycles: ", Style::default().fg(theme.dim)),
            Span::styled(
                self.snapshot
                    .battery_cycles
                    .map(|c| c.to_string())
                    .unwrap_or_else(|| "N/A".into()),
                Style::default().fg(theme.fg),
            ),
            Span::styled(" · power on: ", Style::default().fg(theme.dim)),
            Span::styled(
                self.snapshot.power_on_time.clone(),
                Style::default().fg(theme.fg),
            ),
            Span::styled(" · hotkey toggle: ", Style::default().fg(theme.dim)),
            Span::styled(
                if self.snapshot.hotkey_toggle_active {
                    "active"
                } else {
                    "inactive"
                },
                Style::default().fg(theme.info),
            ),
        ]));
        frame.render_widget(Paragraph::new(lines).wrap(Wrap { trim: false }), area);
    }

    fn render_config(&self, frame: &mut Frame, area: Rect, theme: &Theme) {
        let rows = [
            (
                "monitor.poll_ms",
                format!("{} ms", self.cfg.monitor.poll_ms),
            ),
            (
                "thresholds.pch_warn_c",
                format!("{:.0}°c", self.cfg.thresholds.pch_warn_c),
            ),
            (
                "thresholds.pch_hot_c",
                format!("{:.0}°c", self.cfg.thresholds.pch_hot_c),
            ),
            (
                "thresholds.ssd_warn_c",
                format!("{:.0}°c", self.cfg.thresholds.ssd_warn_c),
            ),
            (
                "thresholds.ssd_hot_c",
                format!("{:.0}°c", self.cfg.thresholds.ssd_hot_c),
            ),
            (
                "hotkey.mode",
                format!(
                    "{} [{}]",
                    mode_name(self.cfg.hotkey.mode),
                    self.cfg.hotkey.mode
                ),
            ),
            (
                "hotkey.custom_speed",
                format!("{} / 229", self.cfg.hotkey.custom_speed),
            ),
            ("theme.preset", self.cfg.theme.preset.label().to_string()),
        ];

        let mut lines = vec![
            Line::from(Span::styled(
                format!(" file: {}", self.cfg_path.display()),
                Style::default().fg(theme.dim),
            )),
            Line::from(""),
        ];
        for (i, (key, val)) in rows.iter().enumerate() {
            let active = i == self.selected_config_row;
            let st = if active {
                theme.selected_row()
            } else {
                Style::default()
            };
            lines.push(Line::from(vec![
                Span::styled(if active { " ▸ " } else { "   " }, st.fg(theme.accent)),
                Span::styled(format!("{key:<26}"), st.fg(theme.fg)),
                Span::styled(val.clone(), st.fg(theme.info).add_modifier(Modifier::BOLD)),
            ]));
        }
        frame.render_widget(Paragraph::new(lines).wrap(Wrap { trim: false }), area);
    }

    fn render_footer(&self, frame: &mut Frame, area: Rect, theme: &Theme) {
        let (chip_text, chip_bg) = if !self.snapshot.driver_available {
            ("no acpi".into(), theme.err)
        } else {
            let bg = match self.snapshot.health {
                HealthLevel::PchHigh | HealthLevel::SsdHigh | HealthLevel::Hot => theme.err,
                HealthLevel::Warm => theme.warn,
                HealthLevel::Cool => match self.view {
                    ActiveView::Monitor => theme.accent,
                    ActiveView::Curves => theme.info,
                    ActiveView::Power => theme.ok,
                    ActiveView::Config => theme.pch,
                },
            };
            let text = match self.view {
                ActiveView::Monitor => self.snapshot.health.chip_label(
                    self.snapshot.cpu_temp_c,
                    self.snapshot.pch.as_ref().map(|p| p.temp_c),
                    self.snapshot.ssd.as_ref().map(|s| s.temp_c),
                    self.snapshot.avg_duty_pct,
                ),
                ActiveView::Curves => "curves".into(),
                ActiveView::Power => "power".into(),
                ActiveView::Config => "config".into(),
            };
            (text, bg)
        };

        let hints: &[(&str, &str)] = match self.view {
            ActiveView::Monitor => &[
                ("m", "mode"),
                ("←→", "speed"),
                ("c", "curves"),
                ("p", "power"),
                ("s", "config"),
                ("r", "refresh"),
                ("?", "help"),
            ],
            ActiveView::Curves => &[
                ("↑↓", "point"),
                ("←→", "speed"),
                ("p", "preset"),
                ("enter", "apply"),
                ("s", "save"),
                ("?", "help"),
            ],
            ActiveView::Power => &[
                ("↑↓", "move"),
                ("enter", "toggle"),
                ("←→", "limit"),
                ("1", "monitor"),
                ("q", "quit"),
            ],
            ActiveView::Config => &[
                ("↑↓", "move"),
                ("←→", "edit"),
                ("s", "save toml"),
                ("1", "monitor"),
                ("q", "quit"),
            ],
        };

        let line = if let Some(msg) = self.active_status() {
            Line::from(vec![
                Span::styled(format!(" {chip_text} "), theme.chip_style(chip_bg)),
                Span::raw(" "),
                Span::styled(msg, Style::default().fg(theme.fg)),
            ])
        } else {
            theme.key_hint_bar(chip_text, chip_bg, hints)
        };
        frame.render_widget(Paragraph::new(line), area);
    }

    fn render_help(&self, frame: &mut Frame, theme: &Theme) {
        let area = centered_rect(58, 12, frame.area());
        frame.render_widget(Clear, area);
        let lines = vec![
            Line::from(Span::styled(
                " aorus-fan keybindings",
                Style::default()
                    .fg(theme.accent)
                    .add_modifier(Modifier::BOLD),
            )),
            Line::from(""),
            Line::from("  1/2/3/4 or Tab   switch monitor / curves / power / config"),
            Line::from("  m / M            cycle fan mode forward / backward (Normal..Fixed)"),
            Line::from("  ←/→ or -/+       adjust fan speed in Auto/Fixed (Shift for ±1)"),
            Line::from("  ↑/↓ or j/k       move selection"),
            Line::from("  ←/→ or h/l       adjust speed / value (Shift for temp)"),
            Line::from("  p                cycle TOML curve preset (curves view)"),
            Line::from("  enter / s        apply to hardware / save TOML config"),
            Line::from("  t                cycle theme preset (auto/grayscale/catppuccin)"),
            Line::from("  r / q            refresh sensors / quit"),
        ];
        frame.render_widget(
            Paragraph::new(lines)
                .wrap(Wrap { trim: false })
                .style(Style::default().bg(theme.row_highlight).fg(theme.fg)),
            area,
        );
    }
}

fn push_bounded(buf: &mut VecDeque<f64>, val: f64, cap: usize) {
    if buf.len() >= cap {
        buf.pop_front();
    }
    buf.push_back(val);
}

fn to_xy(buf: &VecDeque<f64>) -> Vec<(f64, f64)> {
    buf.iter()
        .enumerate()
        .map(|(i, &v)| (i as f64, v))
        .collect()
}

fn fmt_opt_temp(v: Option<f64>) -> String {
    v.map(|t| format!("{t:.1}°C"))
        .unwrap_or_else(|| "N/A".into())
}

fn fan_bar_line<'a>(
    label: &'a str,
    rpm: Option<u32>,
    pwm: Option<u8>,
    mode: &str,
    theme: &Theme,
    color: ratatui::style::Color,
    bar_width: usize,
) -> Line<'a> {
    let pct = pwm.map(|p| ((p as u32 * 100) / 255) as usize).unwrap_or(0);
    let filled = (pct * bar_width) / 100;
    let bar = format!("{}{}", "━".repeat(filled), "─".repeat(bar_width - filled));
    let rpm_s = rpm
        .map(|r| format!("{r:4} rpm"))
        .unwrap_or_else(|| " N/A rpm".into());
    Line::from(vec![
        Span::styled("● ", Style::default().fg(color)),
        Span::styled(format!("{label:<10} "), Style::default().fg(theme.fg)),
        Span::styled(format!("{rpm_s}  "), Style::default().fg(theme.fg)),
        Span::styled(bar, Style::default().fg(color)),
        Span::styled(format!("  {pct:3}%"), Style::default().fg(theme.fg)),
        Span::styled(format!("  ({mode})"), Style::default().fg(theme.dim)),
    ])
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
