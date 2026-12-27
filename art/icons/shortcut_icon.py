"""
The shortcut icon, drawn as a white glyph like the base game's: four detectors joined by their
partnerships, for the detector network (scripts/gui/network_panel.lua).

Usage: python3 -I art/icons/shortcut_icon.py MOD_ROOT
It writes graphics/shortcut/network-x56.png and network-x24.png.
"""

import os
import sys

from PIL import Image, ImageDraw

root = sys.argv[1]
out = os.path.join(root, "graphics", "shortcut")
os.makedirs(out, exist_ok=True)

SS = 8   # supersampling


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


network(56, 3.2, 7).save(os.path.join(out, "network-x56.png"), optimize=True)
network(24, 1.8, 3.4).save(os.path.join(out, "network-x24.png"), optimize=True)
print("Wrote", out)
