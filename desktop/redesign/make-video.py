import argparse
import struct
from pathlib import Path

from PIL import Image


def box(tag, data):
    return tag + struct.pack("<I", len(data)) + data + (b"\0" if len(data) % 2 else b"")


def movie(directory, rate):
    files = sorted((directory / "frames").glob("*.jpg"))
    if not files:
        raise ValueError(f"No recorded frames: {directory}")
    with Image.open(files[0]) as frame:
        width, height = frame.size

    frames = [file.read_bytes() for file in files]
    largest = max(map(len, frames))
    avih = struct.pack("<14I", round(1_000_000 / rate), largest * rate, 0,
                       0x10, len(frames), 0, 1, largest, width, height, 0, 0, 0, 0)
    strh = struct.pack("<4s4sIHHIIIIIIIIhhhh", b"vids", b"MJPG", 0, 0, 0,
                       0, 1, rate, 0, len(frames), largest, 0xFFFFFFFF, 0,
                       0, 0, width, height)
    strf = struct.pack("<IiiHH4sIiiII", 40, width, height, 1, 24, b"MJPG",
                       width * height * 3, 0, 0, 0, 0)
    stream = box(b"LIST", b"strl" + box(b"strh", strh) + box(b"strf", strf))
    headers = box(b"LIST", b"hdrl" + box(b"avih", avih) + stream)
    data = bytearray(b"movi")
    index = bytearray()
    for frame in frames:
        index += struct.pack("<4sIII", b"00dc", 0x10, len(data), len(frame))
        data += box(b"00dc", frame)
    target = directory / "interactions.avi"
    target.write_bytes(box(b"RIFF", b"AVI " + headers + box(b"LIST", data) + box(b"idx1", index)))
    print(f"{target}: {width}x{height}, {len(frames)} frames at {rate} fps")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("directory", nargs="+", type=Path)
    parser.add_argument("--fps", type=int, default=15)
    options = parser.parse_args()
    for path in options.directory:
        movie(path, options.fps)
