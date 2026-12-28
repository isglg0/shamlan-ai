#!/usr/bin/env python3
"""Generate Shamlan AI app icons (gradient + letter F) with stdlib only."""
import struct
import zlib
from pathlib import Path

SIZES = {
    "icon-20@2x.png": 40,
    "icon-20@3x.png": 60,
    "icon-29@2x.png": 58,
    "icon-29@3x.png": 87,
    "icon-40@2x.png": 80,
    "icon-40@3x.png": 120,
    "icon-60@2x.png": 120,
    "icon-60@3x.png": 180,
    "icon-1024.png": 1024,
}


def chunk(kind: bytes, data: bytes) -> bytes:
    return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data) & 0xFFFFFFFF)


def pixel(x: int, y: int, size: int):
    t = (x + y) / (2 * size)
    r = int(18 + 90 * t)
    g = int(16 + 30 * t)
    b = int(64 + 150 * t)
    # Letter F: vertical bar + top bar + middle bar, centered.
    fx0, fx1 = size * 0.36, size * 0.46
    fy0, fy1 = size * 0.24, size * 0.76
    top_y1 = size * 0.34
    mid_y0, mid_y1 = size * 0.45, size * 0.55
    right = size * 0.68
    mid_right = size * 0.60
    in_f = (
        (fx0 <= x <= fx1 and fy0 <= y <= fy1)
        or (fx0 <= x <= right and fy0 <= y <= top_y1)
        or (fx0 <= x <= mid_right and mid_y0 <= y <= mid_y1)
    )
    if in_f:
        return (255, 209, 102)
    return (r, g, b)


def write_png(path: Path, size: int) -> None:
    raw = bytearray()
    for y in range(size):
        raw.append(0)
        for x in range(size):
            raw.extend(pixel(x, y, size))
    png = b"\x89PNG\r\n\x1a\n"
    png += chunk(b"IHDR", struct.pack(">IIBBBBB", size, size, 8, 2, 0, 0, 0))
    png += chunk(b"IDAT", zlib.compress(bytes(raw), 9))
    png += chunk(b"IEND", b"")
    path.write_bytes(png)


def main() -> None:
    out = Path(__file__).resolve().parent.parent / "ShamlanAI" / "Assets.xcassets" / "AppIcon.appiconset"
    out.mkdir(parents=True, exist_ok=True)
    for name, size in SIZES.items():
        write_png(out / name, size)
        print("wrote", name, size)


if __name__ == "__main__":
    main()
