"""
The shortcut icons, drawn as white glyphs like the base game's: a chirp, the signal of a
merging binary, for the observatory statistics (scripts/gui/observatory.lua), and four
detectors joined by their partnerships for the detector network
(scripts/gui/network_panel.lua).

Usage: python3 -I art/icons/shortcut_icon.py MOD_ROOT
It writes graphics/shortcut/observatory-x56.png, observatory-x24.png, network-x56.png and
network-x24.png.
"""

import math
import os
import sys

from PIL import Image, ImageDraw

root = sys.argv[1]
out = os.path.join(root, "graphics", "shortcut")
os.makedirs(out, exist_ok=True)

SS = 8   # supersampling


def chirp(size, width):
    big = size * SS
    im = Image.new("RGBA", (big, big), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    pts = []
    n = 400
    for i in range(n + 1):
        t = i / n
        # Rising in frequency and amplitude to the merger at t = 0.82, then ringing down.
        if t < 0.82:
            phase = 2 * math.pi * 3.25 * (1 - (1 - t / 0.82) ** 1.8)
            amp = 0.1 + 0.3 * (t / 0.82) ** 3
        else:
            phase = 2 * math.pi * 3.25 + 2 * math.pi * 4 * (t - 0.82)
            amp = 0.4 * math.exp(-(t - 0.82) / 0.05)
        x = (0.08 + 0.84 * t) * big
        y = (0.5 - amp * math.sin(phase)) * big
        pts.append((x, y))
    w = round(width * SS)
    d.line(pts, fill=(255, 255, 255, 255), width=w, joint="curve")
    for p in (pts[0], pts[-1]):
        d.ellipse([p[0] - w / 2, p[1] - w / 2, p[0] + w / 2, p[1] + w / 2], fill=(255, 255, 255, 255))
    return im.resize((size, size), Image.LANCZOS)


def network(size, width, dot):
    big = size * SS
    im = Image.new("RGBA", (big, big), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    nodes = [(0.2, 0.28), (0.8, 0.2), (0.7, 0.8), (0.24, 0.74)]
    pts = [(x * big, y * big) for x, y in nodes]
    w = round(width * SS)
    for a, b in ((0, 1), (1, 2), (2, 3), (3, 0), (0, 2)):
        d.line([pts[a], pts[b]], fill=(255, 255, 255, 255), width=w)
    r = dot * SS
    for x, y in pts:
        d.ellipse([x - r, y - r, x + r, y + r], fill=(255, 255, 255, 255))
    return im.resize((size, size), Image.LANCZOS)


chirp(56, 3.6).save(os.path.join(out, "observatory-x56.png"), optimize=True)
chirp(24, 2.0).save(os.path.join(out, "observatory-x24.png"), optimize=True)
network(56, 3.2, 7).save(os.path.join(out, "network-x56.png"), optimize=True)
network(24, 1.8, 3.4).save(os.path.join(out, "network-x24.png"), optimize=True)
print("Wrote", out)
