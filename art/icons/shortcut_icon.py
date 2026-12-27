"""
The shortcut icons, drawn as white glyphs like the base game's: four detectors joined by their
partnerships, for the detector network (scripts/gui/network_panel.lua), and a source of waves with
the ground's trace under it, for the seismic survey (scripts/survey.lua).

Usage: python3 -I art/icons/shortcut_icon.py MOD_ROOT
It writes network and survey, each at 56 and 24 pixels, to graphics/shortcut/.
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


def survey(size, width, dot):
    big = size * SS
    im = Image.new("RGBA", (big, big), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    white, w = (255, 255, 255, 255), round(width * SS)
    cx, cy, r = big / 2, big * 0.5, dot * SS
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=white)
    for k in (0.24, 0.42):
        d.arc([cx - k * big, cy - k * big, cx + k * big, cy + k * big], 205, 335, fill=white, width=w)
    trace = [(0.06, 0.8), (0.28, 0.8), (0.38, 0.66), (0.5, 0.95), (0.62, 0.66), (0.72, 0.8), (0.94, 0.8)]
    d.line([(x * big, y * big) for x, y in trace], fill=white, width=w, joint="curve")
    return im.resize((size, size), Image.LANCZOS)


network(56, 3.2, 7).save(os.path.join(out, "network-x56.png"), optimize=True)
network(24, 1.8, 3.4).save(os.path.join(out, "network-x24.png"), optimize=True)
survey(56, 4, 5).save(os.path.join(out, "survey-x56.png"), optimize=True)
survey(24, 2, 2.4).save(os.path.join(out, "survey-x24.png"), optimize=True)
print("Wrote", out)
