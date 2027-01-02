#!/usr/bin/env python3
"""Put your own logo on the radio: below the clock and as boot screen.

  tools/logo.py LOGO.png [OUTPUT-DIR [TEXT]]     (PNG with transparency, needs ImageMagick)

TEXT is a small line above the logo, for example "powered by".

Writes sendspin-logo and sendspin-start.fb; copy both to /etc on the radio. No logo is shipped with the player.
"""
import struct
import subprocess
import sys

BG = (12, 14, 18)  # like BG in app/ui.h
W, H = 320, 240
FONT = "FreeSans"


def pixels(src, w, h, text="", size=0):
    """Scale to fit w x h on the background colour, text above it, return (width, height, rgb565 list)."""
    base = ["magick", "-background", "none", "(", src, "-resize", f"{w}x{h}", ")"]
    if text:
        base += ["(", "-font", FONT, "-pointsize", str(size), "-fill", "rgb(150,155,165)", f"label:{text}", ")",
                 "+swap", "-gravity", "center", "-append", "+repage"]
    base += ["-background", "rgb(%d,%d,%d)" % BG, "-flatten"]
    dim = subprocess.run(base + ["-format", "%w %h", "info:"], check=True, capture_output=True, text=True).stdout
    w, h = map(int, dim.split())
    d = subprocess.run(base + ["-depth", "8", "rgb:-"], check=True, capture_output=True).stdout
    return w, h, [(d[i] >> 3) << 11 | (d[i + 1] >> 2) << 5 | d[i + 2] >> 3 for i in range(0, w * h * 3, 3)]


def main():
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    out = sys.argv[2] if len(sys.argv) > 2 else "."
    text = sys.argv[3] if len(sys.argv) > 3 else ""
    w, h, px = pixels(sys.argv[1], 200, 34, text, 15)
    with open(f"{out}/sendspin-logo", "wb") as f:
        f.write(b"SLOG" + struct.pack(f"<HH{len(px)}H", w, h, *px))
    w, h, px = pixels(sys.argv[1], 230, 120, text, 20)
    bg = (BG[0] >> 3) << 11 | (BG[1] >> 2) << 5 | BG[2] >> 3
    fb, x0, y0 = [bg] * (W * H), (W - w) // 2, (H - h) // 2
    for y in range(h):
        for x in range(w):  # the panel is mounted rotated: see Screen::flush()
            fb[(W - 1 - x0 - x) * H + y0 + y] = px[y * w + x]
    with open(f"{out}/sendspin-start.fb", "wb") as f:
        f.write(struct.pack(f"<{W * H}H", *fb))


main()
