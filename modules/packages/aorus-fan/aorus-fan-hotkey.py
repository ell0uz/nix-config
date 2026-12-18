#!/usr/bin/env python3
"""Listen for KEY_PROG2 (XF86Launch2) across input devices and invoke `aorus-fan toggle`."""

from __future__ import annotations

import selectors
import subprocess
import sys
import time

import evdev
from evdev import ecodes


def close_devices(devices: dict[int, evdev.InputDevice]) -> None:
    """Best-effort cleanup for every opened evdev input device."""
    for dev in list(devices.values()):
        try:
            dev.close()
        except OSError:
            pass
    devices.clear()


def open_prog2_devices() -> dict[int, evdev.InputDevice]:
    devices: dict[int, evdev.InputDevice] = {}
    for path in evdev.list_devices():
        dev: evdev.InputDevice | None = None
        keep = False
        try:
            dev = evdev.InputDevice(path)
            caps = dev.capabilities()
            if ecodes.EV_KEY in caps and ecodes.KEY_PROG2 in caps[ecodes.EV_KEY]:
                devices[dev.fd] = dev
                keep = True
        except OSError:
            continue
        finally:
            if dev is not None and not keep:
                try:
                    dev.close()
                except OSError:
                    pass
    return devices


def main() -> None:
    aorus_fan_bin = sys.argv[1] if len(sys.argv) > 1 else "aorus-fan"

    while True:
        devices = open_prog2_devices()
        if not devices:
            time.sleep(5)
            continue

        sel = selectors.DefaultSelector()
        try:
            for dev in devices.values():
                sel.register(dev.fd, selectors.EVENT_READ, dev)

            while True:
                for key, _ in sel.select(timeout=10):
                    dev = key.data
                    for event in dev.read():
                        # value == 1 is key press (ignore 0 release and 2 repeat)
                        if (
                            event.type == ecodes.EV_KEY
                            and event.code == ecodes.KEY_PROG2
                            and event.value == 1
                        ):
                            subprocess.run([aorus_fan_bin, "toggle"], check=False)
        except OSError:
            time.sleep(2)
            continue
        finally:
            try:
                sel.close()
            finally:
                close_devices(devices)


if __name__ == "__main__":
    main()
