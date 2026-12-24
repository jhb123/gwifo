"""
Trim the icon renders and put them in the mod.

Usage: python3 -I finish_icons.py RENDER_DIR MOD_ROOT

RENDER_DIR holds one <kind>--<name>.png for each icon that icons.py rendered, where kind
is technology, item or group. Each is trimmed to what it shows, centred on a square with a small
margin and a dark outline (outline.py), and scaled to 256 px for a technology, 64 px for an item or 128 px for an item group. It
is written to MOD_ROOT/graphics/technology/, graphics/icons/ or graphics/item-group/, as
<name>.png without the name's gw- prefix.
"""

import os
import sys

from PIL import Image

sys.dont_write_bytecode = True   # no __pycache__ in art/icons
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from outline import outline  # noqa: E402

SIZE = {"technology": 256, "item": 64, "group": 128}
FOLDER = {"technology": "graphics/technology", "item": "graphics/icons", "group": "graphics/item-group"}
# The size the game shows each kind at: a technology in the tree, an item in a slot, a
# group on its tab.
SHOWN = {"technology": 64, "item": 32, "group": 64}

render_dir, mod_root = sys.argv[1], sys.argv[2]
done = 0
for f in sorted(os.listdir(render_dir)):
    if not f.endswith(".png") or "--" not in f:
        continue
    kind, name = f[:-4].split("--", 1)
    im = Image.open(os.path.join(render_dir, f)).convert("RGBA")
    bbox = im.getchannel("A").point(lambda v: 255 if v > 8 else 0).getbbox()
    if bbox is None:
        sys.exit(f"{f} is empty")
    im = im.crop(bbox)
    side = round(max(im.size) * 1.1)
    square = Image.new("RGBA", (side, side), (0, 0, 0, 0))
    square.paste(im, ((side - im.width) // 2, (side - im.height) // 2))
    # A band about 1.5 px wide once the icon is down to the size the game shows it at.
    square = outline(square, 1.5 * side / SHOWN[kind])
    path = os.path.join(mod_root, FOLDER[kind], name.removeprefix("gw-") + ".png")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    square.resize((SIZE[kind], SIZE[kind]), Image.LANCZOS).save(path, optimize=True)
    done += 1
print("Wrote", done, "icons")
