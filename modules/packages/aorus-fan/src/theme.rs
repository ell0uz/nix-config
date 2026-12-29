use ratatui::{
    style::{Color, Modifier, Style},
    text::{Line, Span},
};
use serde::{Deserialize, Serialize};

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize, Default)]
#[serde(rename_all = "lowercase")]
pub enum ThemePreset {
    /// Inherits the terminal emulator's muted palette (jjui-style default).
    #[default]
    Auto,
    /// Monochrome 256-color grayscale inspired by starship.nix.
    Grayscale,
    /// Explicit Catppuccin Macchiato palette.
    Catppuccin,
}

impl ThemePreset {
    pub fn next(self) -> Self {
        match self {
            Self::Auto => Self::Grayscale,
            Self::Grayscale => Self::Catppuccin,
            Self::Catppuccin => Self::Auto,
        }
    }

    pub fn label(self) -> &'static str {
        match self {
            Self::Auto => "auto",
            Self::Grayscale => "grayscale",
            Self::Catppuccin => "catppuccin",
        }
    }
}

#[derive(Debug, Clone, Serialize, Deserialize, Default)]
pub struct ThemeConfig {
    #[serde(default)]
    pub preset: ThemePreset,
}

#[derive(Debug, Clone, Copy)]
pub struct Theme {
    pub fg: Color,
    pub dim: Color,
    pub accent: Color,
    pub info: Color,
    pub ok: Color,
    pub warn: Color,
    pub err: Color,
    pub pch: Color,
    pub ssd: Color,
    pub row_highlight: Color,
    pub chip_fg: Color,
}

impl Theme {
    pub fn from_preset(preset: ThemePreset) -> Self {
        match preset {
            ThemePreset::Auto => Self {
                fg: Color::Reset,
                dim: Color::DarkGray,
                accent: Color::Magenta,
                info: Color::Blue,
                ok: Color::Green,
                warn: Color::Yellow,
                err: Color::Red,
                pch: Color::Cyan,
                ssd: Color::LightYellow,
                row_highlight: Color::Reset,
                chip_fg: Color::Reset,
            },
            ThemePreset::Grayscale => Self {
                fg: Color::Indexed(252),
                dim: Color::Indexed(243),
                accent: Color::Indexed(255),
                info: Color::Indexed(249),
                ok: Color::Indexed(250),
                warn: Color::Indexed(253),
                err: Color::Indexed(255),
                pch: Color::Indexed(247),
                ssd: Color::Indexed(245),
                row_highlight: Color::Indexed(237),
                chip_fg: Color::Indexed(234),
            },
            ThemePreset::Catppuccin => Self {
                fg: Color::Rgb(202, 211, 245),
                dim: Color::Rgb(110, 115, 141),
                accent: Color::Rgb(245, 189, 230),
                info: Color::Rgb(138, 173, 244),
                ok: Color::Rgb(166, 218, 149),
                warn: Color::Rgb(238, 212, 159),
                err: Color::Rgb(237, 135, 150),
                pch: Color::Rgb(139, 213, 202),
                ssd: Color::Rgb(245, 169, 127),
                row_highlight: Color::Rgb(54, 58, 79),
                chip_fg: Color::Rgb(24, 25, 38),
            },
        }
    }

    pub fn chip_style(&self, bg: Color) -> Style {
        if self.chip_fg == Color::Reset {
            Style::default()
                .fg(bg)
                .add_modifier(Modifier::REVERSED | Modifier::BOLD)
        } else {
            Style::default()
                .fg(self.chip_fg)
                .bg(bg)
                .add_modifier(Modifier::BOLD)
        }
    }

    pub fn selected_row(&self) -> Style {
        if self.row_highlight == Color::Reset {
            Style::default()
                .fg(self.fg)
                .add_modifier(Modifier::REVERSED)
        } else {
            Style::default().bg(self.row_highlight).fg(self.fg)
        }
    }

    pub fn key_hint_bar<'a>(
        &self,
        chip_text: impl Into<String>,
        chip_bg: Color,
        hints: &[(&'a str, &'a str)],
    ) -> Line<'a> {
        let mut spans = Vec::with_capacity(hints.len() * 4 + 2);
        spans.push(Span::styled(
            format!(" {} ", chip_text.into()),
            self.chip_style(chip_bg),
        ));
        spans.push(Span::raw(" "));

        for (idx, (key, label)) in hints.iter().enumerate() {
            if idx > 0 {
                spans.push(Span::styled(" · ", Style::default().fg(self.dim)));
            }
            spans.push(Span::styled(*key, Style::default().fg(self.accent)));
            spans.push(Span::raw(" "));
            spans.push(Span::styled(*label, Style::default().fg(self.dim)));
        }
        Line::from(spans)
    }
}
