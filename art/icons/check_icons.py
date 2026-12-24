"""
Check that the mod's own icons stand out on the coloured slots the game draws them on.

Usage: python3 -I check_icons.py MOD_ROOT OUT.png

The technology tree draws a technology's icon on a red slot while it is unavailable, a
yellow one while it is conditionally available, a tan one while it can be researched,
and a green one once it is researched. Items sit on the same colours in the tree's
costs and unlocks. The colours below are the middles of those slots in the game's GUI
sheet, data/core/graphics/gui-new.png.

Each icon is scaled to the size the game shows it at, 64 px for a technology in the tree
and 32 px for an item, where thin lines blur into the slot. It is laid on each colour,
and a pixel of the icon counts as lost when it differs from the slot by less than LOST
in RGB. An icon fails if more than MAX_LOST of it, by alpha, is lost on any colour,
since its shape then breaks up on that slot. OUT.png shows every icon on every colour,
for a look by eye as well, and the script exits 1 if any icon fails.
"""

import glob
import math
import os
import sys

from PIL import Image, ImageDraw

SLOTS = {
    "red": (212, 83, 87),
    "yellow": (206, 133, 31),
    "tan": (205, 181, 123),
    "green": (1, 200, 92),
}
# The size each kind of icon is shown at: a technology in the tree, an item in a slot, an
# item group on its tab.
SHOWN = {"technology": 64, "item": 32, "group": 64}
LOST = 70
MAX_LOST = 0.2
CELL = 96

root, out = sys.argv[1], sys.argv[2]
files = sorted(glob.glob(os.path.join(root, "graphics/technology/*.png")))
files += sorted(glob.glob(os.path.join(root, "graphics/icons/*.png")))
files += sorted(glob.glob(os.path.join(root, "graphics/parts/*/icon.png")))
files += sorted(glob.glob(os.path.join(root, "graphics/item-group/*.png")))

sheet = Image.new("RGBA", (CELL * len(SLOTS) + 260, CELL * len(files)), (36, 36, 40, 255))
draw = ImageDraw.Draw(sheet)
failed = []
for row, f in enumerate(files):
    icon = Image.open(f).convert("RGBA")
    small = icon.resize((CELL - 16, CELL - 16), Image.LANCZOS)
    name = os.path.relpath(f, root)
    kind = "technology" if "/technology/" in name else "group" if "/item-group/" in name else "item"
    worst = (0, "")
    for col, (slot, rgb) in enumerate(SLOTS.items()):
        tile = Image.new("RGBA", (CELL - 4, CELL - 4), rgb + (255,))
        tile.alpha_composite(small, (6, 6))
        sheet.alpha_composite(tile, (col * CELL + 2, row * CELL + 2))
        # The share of the icon, by alpha, that differs little from the slot once drawn on it.
        shown = icon.resize((SHOWN[kind],) * 2, Image.LANCZOS)
        flat = Image.new("RGBA", shown.size, rgb + (255,))
        flat.alpha_composite(shown)
        total = lost = 0.0
        for (r, g, b, _), (_, _, _, a) in zip(flat.getdata(), shown.getdata()):
            if a < 16:
                continue
            w = a / 255
            total += w
            if math.dist((r, g, b), rgb) < LOST:
                lost += w
        share = lost / total if total else 1.0
        worst = max(worst, (share, slot))
    ok = worst[0] <= MAX_LOST
    if not ok:
        failed.append(f"{name}: {worst[0]:.0%} lost on {worst[1]}")
    draw.text((len(SLOTS) * CELL + 8, row * CELL + CELL // 2 - 12), name, fill=(230, 230, 230, 255))
    draw.text((len(SLOTS) * CELL + 8, row * CELL + CELL // 2 + 2),
              f"worst {worst[0]:.0%} on {worst[1]}" + ("" if ok else "  FAIL"),
              fill=(120, 230, 120, 255) if ok else (255, 110, 110, 255))
sheet.save(out)
print(f"checked {len(files)} icons on {', '.join(SLOTS)}; sheet in {out}")
for line in failed:
    print("FAIL", line)
sys.exit(1 if failed else 0)
