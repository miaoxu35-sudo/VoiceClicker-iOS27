#!/usr/bin/env python3
"""Pure-stdlib Blue & White Liquid Glass PNG app icon generator for VoiceClicker."""
import math
import os
import struct
import sys
import zlib


def write_png(path, width, height, rgba):
    def chunk(tag, data):
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)

    raw = bytearray()
    stride = width * 4
    for y in range(height):
        raw.append(0)
        raw.extend(rgba[y * stride : (y + 1) * stride])

    ihdr = struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0)
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", zlib.compress(bytes(raw), 9)) + chunk(b"IEND", b"")
    with open(path, "wb") as f:
        f.write(png)


def render_icon(size):
    buf = bytearray(size * size * 4)
    cx = cy = size * 0.5
    for y in range(size):
        for x in range(size):
            nx = (x + 0.5) / size
            ny = (y + 0.5) / size

            # Bright iOS 27 Sky Blue -> Apple Blue gradient
            t = 0.55 * ny + 0.45 * nx
            r = 56.0 * (1.0 - t) + 0.0 * t
            g = 186.0 * (1.0 - t) + 106.0 * t
            b = 255.0 * (1.0 - t) + 255.0 * t

            dx = x + 0.5 - cx
            dy = y + 0.5 - cy
            dist = math.hypot(dx, dy) / size

            # Translucent porcelain-white glass central sphere + bright rim
            disc_r = 0.35
            disc_a = max(0.0, min(1.0, (disc_r - dist) * size + 0.5))
            if disc_a > 0.0:
                hl = max(0.0, 1.0 - math.hypot(nx - 0.35, ny - 0.30) * 2.5)
                blend = (0.78 + 0.16 * hl) * disc_a
                r = r * (1.0 - blend) + 248.0 * blend
                g = g * (1.0 - blend) + 252.0 * blend
                b = b * (1.0 - blend) + 255.0 * blend

            rim_d = abs(dist - disc_r) * size - 1.5
            rim_a = max(0.0, min(1.0, 0.8 - rim_d)) * 0.95
            if rim_a > 0.0:
                r = r * (1.0 - rim_a) + 255.0 * rim_a
                g = g * (1.0 - rim_a) + 255.0 * rim_a
                b = b * (1.0 - rim_a) + 255.0 * rim_a

            # 5 crisp Apple Blue waveform bars inside the white glass disc
            bar_a = 0.0
            bars = [(-0.14, 0.08), (-0.07, 0.15), (0.0, 0.21), (0.07, 0.15), (0.14, 0.08)]
            bar_hw = 0.022
            for bx, bh in bars:
                rx = abs((nx - 0.5) - bx)
                ry = abs(ny - 0.5)
                if rx <= bar_hw and ry <= bh:
                    if ry <= bh - bar_hw:
                        bar_a = 1.0
                    else:
                        cap_d = math.hypot(rx, ry - (bh - bar_hw))
                        bar_a = max(bar_a, max(0.0, min(1.0, (bar_hw - cap_d) * size + 0.5)))

            if bar_a > 0.0:
                r = r * (1.0 - bar_a) + 0.0 * bar_a
                g = g * (1.0 - bar_a) + 122.0 * bar_a
                b = b * (1.0 - bar_a) + 255.0 * bar_a

            idx = (y * size + x) * 4
            buf[idx] = int(max(0, min(255, r)))
            buf[idx + 1] = int(max(0, min(255, g)))
            buf[idx + 2] = int(max(0, min(255, b)))
            buf[idx + 3] = 255
    return bytes(buf)


def main():
    out_dir = sys.argv[1] if len(sys.argv) > 1 else "."
    os.makedirs(out_dir, exist_ok=True)
    for name, sz in [
        ("AppIcon60x60@2x.png", 120),
        ("AppIcon60x60@3x.png", 180),
        ("AppIcon76x76@2x.png", 152),
    ]:
        write_png(os.path.join(out_dir, name), sz, sz, render_icon(sz))


if __name__ == "__main__":
    main()
