#!/usr/bin/env python3
"""Listen for KEY_PROG2 (XF86Launch2) across input devices and invoke `aorus-fan toggle`."""

import selectors
import subprocess
import sys
import time

import evdev
from evdev import ecodes


def open_prog2_devices():
    devices = {}
    for path in evdev.list_devices():
        try:
            dev = evdev.InputDevice(path)
            caps = dev.capabilities()
            if ecodes.EV_KEY in caps and ecodes.KEY_PROG2 in caps[ecodes.EV_KEY]:
                devices[dev.fd] = dev
            else:
                dev.close()
        except OSError:
            continue
    return devices


def main():
    aorus_fan_bin = sys.argv[1] if len(sys.argv) > 1 else "aorus-fan"

    while True:
        devices = open_prog2_devices()
        if not devices:
            time.sleep(5)
            continue

        sel = selectors.DefaultSelector()
        for dev in devices.values():
            sel.register(dev.fd, selectors.EVENT_READ, dev)

        try:
            while True:
                for key, _ in sel.select(timeout=10):
                    dev = key.data
                    try:
                        for event in dev.read():
                            # value == 1 is key press (ignore 0 release and 2 repeat)
                            if (
                                event.type == ecodes.EV_KEY
                                and event.code == ecodes.KEY_PROG2
                                and event.value == 1
                            ):
                                subprocess.run([aorus_fan_bin, "toggle"], check=False)
                    except OSError:
                        sel.close()
                        for d in devices.values():
                            try:
                                d.close()
                            except OSError:
                                pass
                        raise
        except OSError:
            time.sleep(2)
            continue


if __name__ == "__main__":
    main()
