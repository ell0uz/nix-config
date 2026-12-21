use std::collections::HashMap;
use std::io;
use std::os::fd::{AsRawFd, RawFd};
use std::process::Command;
use std::thread;
use std::time::{Duration, Instant};

use evdev::{Device, EventSummary, KeyCode};
use polling::{Event, Events, Poller};

const TARGET_NAME_PREFIX: &str = "GIGABYTE USB-HID Keyboard";
const FALLBACK_RESCAN_INTERVAL: Duration = Duration::from_secs(60);

fn matches_target_device(dev: &Device) -> bool {
    let name_matches = dev
        .name()
        .is_some_and(|name| name.starts_with(TARGET_NAME_PREFIX));

    if !name_matches {
        return false;
    }

    dev.supported_keys()
        .is_some_and(|keys| keys.contains(KeyCode::KEY_PROG2))
}

/// Opens matching devices and sets each to non-blocking mode.
fn find_target_devices() -> HashMap<RawFd, Device> {
    let mut devices = HashMap::new();

    for (_, dev) in evdev::enumerate() {
        if !matches_target_device(&dev) {
            continue;
        }

        if let Err(err) = dev.set_nonblocking(true) {
            eprintln!("failed to set non-blocking mode on {:?}: {err}", dev.name());
            continue;
        }

        devices.insert(dev.as_raw_fd(), dev);
    }

    devices
}

fn trigger_toggle(target_bin: &str) {
    if let Err(err) = Command::new(target_bin).arg("toggle").spawn() {
        eprintln!("failed to run `{target_bin} toggle`: {err}");
    }
}

fn drain_device(dev: &mut Device, target_bin: &str) -> Result<(), io::Error> {
    loop {
        match dev.fetch_events() {
            Ok(events) => {
                for event in events {
                    if let EventSummary::Key(_, KeyCode::KEY_PROG2, 1) = event.destructure() {
                        trigger_toggle(target_bin);
                    }
                }
            }
            Err(err) if err.kind() == io::ErrorKind::WouldBlock => return Ok(()),
            Err(err) => return Err(err),
        }
    }
}

fn register_new_devices(poller: &Poller, devices: &mut HashMap<RawFd, Device>) {
    for (fd, dev) in find_target_devices() {
        if devices.contains_key(&fd) {
            continue;
        }

        let key = fd as usize;
        // SAFETY: `dev` remains alive in `devices` until removed from `poller`.
        if let Err(err) = unsafe { poller.add(&dev, Event::readable(key)) } {
            eprintln!("failed to register fd {fd} with poller: {err}");
            continue;
        }

        devices.insert(fd, dev);
    }
}

/// Listens for KEY_PROG2 on `GIGABYTE USB-HID Keyboard*` devices and runs `<target_bin> toggle`.
fn main() {
    let target_bin = std::env::args()
        .nth(1)
        .unwrap_or_else(|| "aorus-fan".to_string());

    let poller = Poller::new().expect("failed to create poller");
    let mut events = Events::new();
    let mut devices: HashMap<RawFd, Device> = HashMap::new();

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
            let fd = ev.key as RawFd;
            if let Some(dev) = devices.get_mut(&fd) {
                if let Err(err) = drain_device(dev, &target_bin) {
                    eprintln!("error reading fd {fd}: {err}");
                    stale_fds.push(fd);
                } else if let Err(err) = poller.modify(&*dev, Event::readable(ev.key)) {
                    eprintln!("failed to re-arm fd {fd}: {err}");
                    stale_fds.push(fd);
                }
            }
        }

        for fd in stale_fds {
            if let Some(dev) = devices.remove(&fd) {
                let _ = poller.delete(&dev);
            }
        }
    }
}
