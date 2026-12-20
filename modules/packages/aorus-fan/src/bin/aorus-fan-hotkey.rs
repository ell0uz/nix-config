use std::process::Command;
use std::thread;
use std::time::Duration;

use evdev::{Device, EventSummary, KeyCode};

/// Listens for KEY_PROG2 (XF86Launch2) across input devices and runs `aorus-fan toggle`.
fn main() {
    let target_bin = std::env::args()
        .nth(1)
        .unwrap_or_else(|| "aorus-fan".to_string());

    loop {
        let mut devices: Vec<Device> = evdev::enumerate()
            .filter_map(|(_, dev)| {
                let supported = dev.supported_keys()?;
                supported
                    .contains(KeyCode::KEY_PROG2)
                    .then_some(dev)
            })
            .collect();

        if devices.is_empty() {
            thread::sleep(Duration::from_secs(5));
            continue;
        }

        let mut had_error = false;
        while !had_error {
            for dev in &mut devices {
                match dev.fetch_events() {
                    Ok(events) => {
                        for event in events {
                            if let EventSummary::Key(_, KeyCode::KEY_PROG2, 1) = event.destructure()
                            {
                                let _ = Command::new(&target_bin).arg("toggle").status();
                            }
                        }
                    }
                    Err(_) => {
                        had_error = true;
                        break;
                    }
                }
            }
        }
        thread::sleep(Duration::from_secs(2));
    }
}
