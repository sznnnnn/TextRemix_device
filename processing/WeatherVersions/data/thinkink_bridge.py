"""Read an AHT20 sample or send a four-color frame to the ThinkInk Feather."""

import argparse
from contextlib import contextmanager
import errno
import json
import math
import os
from pathlib import Path
import sys
import time

from PIL import Image
import serial


CONFIG = Path(__file__).with_name("bridge-config.json")
WIDTH, HEIGHT = 384, 180
ROW_BYTES = WIDTH // 4
PALETTE = {(255, 255, 255): 0, (0, 0, 0): 1, (204, 34, 34): 2, (230, 184, 0): 3}


@contextmanager
def open_feather(wait_for_sample=False):
    config = json.loads(CONFIG.read_text(encoding="utf-8-sig"))
    port = config.get("serial_port", "").strip()
    if not port:
        raise RuntimeError("Set serial_port in bridge-config.json to the Feather's port.")

    options = {"exclusive": True} if os.name == "posix" else {}
    with serial.Serial(baudrate=115200, timeout=4, write_timeout=4, **options) as board:
        board.port = port
        board.dtr = True  # Native USB CDC uses DTR to mark a connected host.
        board.rts = False
        deadline = time.monotonic() + (2 if wait_for_sample else 0)
        while True:
            try:
                board.open()
                break
            except serial.SerialException as exc:
                busy = exc.errno in {errno.EBUSY, errno.EAGAIN} or "exclusively lock" in str(exc)
                if not busy or time.monotonic() >= deadline:
                    raise RuntimeError(f"Close Serial Monitor or other serial apps and check {port}. {exc}") from exc
                time.sleep(0.15)
        time.sleep(0.3)
        board.reset_input_buffer()
        yield board


def read_sample():
    with open_feather() as board:
        board.write(b"T")
        reply = board.readline().decode("ascii", errors="replace").strip()

    if not reply:
        raise RuntimeError("No temperature reply. Check the Feather port and wait for any screen refresh.")
    try:
        sample = json.loads(reply)
    except json.JSONDecodeError as exc:
        raise RuntimeError(f"Expected the ThinkInk sketch's JSON. Received {reply!r}.") from exc
    if not isinstance(sample, dict) or sample.get("sensor") != "AHT20":
        raise RuntimeError("Upload WeatherPoetry_ThinkInk.ino to the selected Feather port.")
    if sample.get("error"):
        raise RuntimeError(f"{sample['error']}: check the AHT20 STEMMA QT cable or the four I2C wires.")

    for field in ("temperatureC", "humidityRH"):
        value = sample.get(field)
        if type(value) not in (int, float) or not math.isfinite(value):
            raise RuntimeError(f"The AHT20 returned an invalid {field} reading.")
    if not 0 <= sample["humidityRH"] <= 100:
        raise RuntimeError("The AHT20 relative humidity is outside 0–100%.")
    return sample


def pack_frame(png):
    with Image.open(png) as image:
        if image.size != (WIDTH, HEIGHT):
            raise ValueError(f"Expected a {WIDTH} × {HEIGHT} Processing export.")
        rgb = image.convert("RGB").tobytes()

    try:
        indices = bytes(PALETTE[pixel] for pixel in zip(rgb[::3], rgb[1::3], rgb[2::3]))
    except KeyError as exc:
        raise ValueError(f"Unexpected color {exc.args[0]}. Export the frame with S in Processing.") from exc

    packed = bytearray()
    for start in range(0, len(indices), 4):
        first, second, third, fourth = indices[start:start + 4]
        packed.append(first << 6 | second << 4 | third << 2 | fourth)
    return packed


def send_frame(png):
    frame = pack_frame(png)
    with open_feather(wait_for_sample=True) as board:
        board.write(b"F")
        for row in range(HEIGHT):
            if board.read(1) != b"R":
                raise RuntimeError(f"Feather stopped responding at row {row + 1}. Check USB and retry.")
            offset = row * ROW_BYTES
            board.write(frame[offset:offset + ROW_BYTES])

        board.timeout = 60
        if board.read(1) != b"K":
            raise RuntimeError("Screen refresh timed out. Power off, check the FPC adapter, then test D in Arduino IDE.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="command", required=True)
    commands.add_parser("sample")
    commands.add_parser("frame").add_argument("png", type=Path)
    args = parser.parse_args()

    try:
        if args.command == "sample":
            print(json.dumps(read_sample()))
        else:
            send_frame(args.png)
            print("EPD_OK")
    except (OSError, RuntimeError, ValueError) as exc:
        print(str(exc), file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
