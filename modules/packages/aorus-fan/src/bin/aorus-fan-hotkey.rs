use std::collections::{HashMap, HashSet};
use std::fs;
use std::io;
use std::os::fd::{AsRawFd, RawFd};
use std::path::PathBuf;
use std::process::Command;
use std::thread;
use std::time::{Duration, Instant};

use evdev::{Device, EventSummary, KeyCode};
use polling::{Event, Events, Poller};

const TARGET_NAME_PREFIXES: &[&str] = &["GIGABYTE USB-HID Keyboard", "kanata"];
const FALLBACK_RESCAN_INTERVAL: Duration = Duration::from_secs(60);
const DEBOUNCE_WINDOW: Duration = Duration::from_millis(250);

struct TrackedDevice {
    path: PathBuf,
    dev: Device,
}

fn matches_target_device(dev: &Device) -> bool {
    let name_matches = dev.name().is_some_and(|name| {
        TARGET_NAME_PREFIXES
            .iter()
            .any(|prefix| name.starts_with(prefix))
    });

    if !name_matches {
        return false;
    }

    dev.supported_keys()
        .is_some_and(|keys| keys.contains(KeyCode::KEY_PROG2))
}

fn trigger_toggle(target_bin: &str) {
    match Command::new(target_bin).arg("toggle").status() {
        Ok(status) if !status.success() => {
            eprintln!("`{target_bin} toggle` exited with status: {status}");
        }
        Err(err) => {
            eprintln!("failed to run `{target_bin} toggle`: {err}");
        }
        Ok(_) => {}
    }
}

fn drain_device(
    dev: &mut Device,
    target_bin: &str,
    last_trigger: &mut Option<Instant>,
) -> Result<(), io::Error> {
    loop {
        match dev.fetch_events() {
            Ok(events) => {
                for event in events {
                    // value == 1 is key press (ignore 0 = release, 2 = repeat)
                    if let EventSummary::Key(_, KeyCode::KEY_PROG2, 1) = event.destructure() {
                        let now = Instant::now();
                        if last_trigger
                            .is_none_or(|prev| now.duration_since(prev) >= DEBOUNCE_WINDOW)
                        {
                            *last_trigger = Some(now);
                            trigger_toggle(target_bin);
                        }
                    }
                }
            }
            Err(err) if err.kind() == io::ErrorKind::WouldBlock => return Ok(()),
            Err(err) => return Err(err),
        }
    }
}

fn register_new_devices(poller: &Poller, devices: &mut HashMap<RawFd, TrackedDevice>) {
    let open_paths: HashSet<PathBuf> = devices.values().map(|d| d.path.clone()).collect();

    for (path, dev) in evdev::enumerate() {
        let canon_path = fs::canonicalize(&path).unwrap_or(path);
        if open_paths.contains(&canon_path) {
            continue;
        }

        if !matches_target_device(&dev) {
            continue;
        }

        if let Err(err) = dev.set_nonblocking(true) {
            eprintln!("failed to set non-blocking mode on {:?}: {err}", dev.name());
            continue;
        }

        let fd = dev.as_raw_fd();
        let Ok(key) = usize::try_from(fd) else {
            continue;
        };

        // SAFETY: `dev` remains alive in `devices` until removed from `poller`.
        if let Err(err) = unsafe { poller.add(&dev, Event::readable(key)) } {
            eprintln!("failed to register fd {fd} with poller: {err}");
            continue;
        }

        devices.insert(
            fd,
            TrackedDevice {
                path: canon_path,
                dev,
            },
        );
    }
}

/// Listens for KEY_PROG2 on `GIGABYTE USB-HID Keyboard*` devices and runs `<target_bin> toggle`.
fn main() {
    let target_bin = std::env::args()
        .nth(1)
        .unwrap_or_else(|| "aorus-fan".to_string());

    let poller = Poller::new().expect("failed to create poller");
    let mut events = Events::new();
    let mut devices: HashMap<RawFd, TrackedDevice> = HashMap::new();
    let mut last_trigger: Option<Instant> = None;

    register_new_devices(&poller, &mut devices);
    let mut last_scan = Instant::now();

    loop {
        if devices.is_empty() {
            thread::sleep(Duration::from_secs(2));
            register_new_devices(&poller, &mut devices);
            last_scan = Instant::now();
            continue;
        }

        if last_scan.elapsed() >= FALLBACK_RESCAN_INTERVAL {
            register_new_devices(&poller, &mut devices);
            last_scan = Instant::now();
        }

        events.clear();
        if let Err(err) = poller.wait(&mut events, Some(Duration::from_secs(5))) {
            if err.kind() == io::ErrorKind::Interrupted {
                continue;
            }
            eprintln!("poll wait failed: {err}");
            thread::sleep(Duration::from_secs(1));
            continue;
        }

        let mut stale_fds = Vec::new();

        for ev in events.iter() {
            let Ok(fd) = RawFd::try_from(ev.key) else {
                continue;
            };
            if let Some(tracked) = devices.get_mut(&fd) {
                if let Err(err) = drain_device(&mut tracked.dev, &target_bin, &mut last_trigger) {
                    eprintln!("error reading fd {fd}: {err}");
                    stale_fds.push(fd);
                } else if let Err(err) = poller.modify(&tracked.dev, Event::readable(ev.key)) {
                    eprintln!("failed to re-arm fd {fd}: {err}");
                    stale_fds.push(fd);
                }
            }
        }

        for fd in stale_fds {
            if let Some(tracked) = devices.remove(&fd) {
                let _ = poller.delete(&tracked.dev);
            }
        }
    }
}
