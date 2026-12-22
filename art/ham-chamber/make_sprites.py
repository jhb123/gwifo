"""
Turn the Blender sprite renders into game sprites.

Usage: python3 -I make_sprites.py RENDER_DIR MOD_ROOT

RENDER_DIR holds what ham_chamber.py wrote for the sprite views: for each of
chamber-blue, chamber-yellow, tubes and lamps, a -main.png, a -shadow.png, a -glow.png
if anything glows, and a .json that gives the screen frame of the render and of each
sprite in it. The script scales each render to 64 px a tile, cuts out each sprite, trims
it, and turns the shadow pass into a black shadow sprite. Only the arm lamps glow; the
chambers are light tight. It writes the PNGs under MOD_ROOT/graphics and their sizes and
offsets to MOD_ROOT/prototypes/sprite_data.lua.
"""

import json
import os
import sys

from PIL import Image

TILE_PX = 64

render_dir, mod_root = sys.argv[1], sys.argv[2]


def load(stem):
    with open(os.path.join(render_dir, stem + ".json")) as f:
        info = json.load(f)
    x0, x1, u0, u1 = info["frame"]
    ppm = info["px_per_m"]
    size = (round((x1 - x0) * ppm), round((u1 - u0) * ppm))
    main = Image.open(os.path.join(render_dir, stem + "-main.png")).convert("RGBA").resize(size, Image.LANCZOS)
    shadow = Image.open(os.path.join(render_dir, stem + "-shadow.png")).convert("RGBA").resize(size, Image.LANCZOS)
    # The shadow catcher's alpha is the shadow's strength. Factorio wants black, with the
    # full shadow opaque.
    a = shadow.getchannel("A")
    hist = a.histogram()
    total = sum(hist[1:])
    seen, p99 = 0, 255
    for v in range(1, 256):
        seen += hist[v]
        if seen >= 0.99 * total:
            p99 = v
            break
    a = a.point(lambda v: min(255, round(v * 255 / max(p99, 1))))
    black = Image.new("RGBA", size, (0, 0, 0, 0))
    black.putalpha(a)
    glow = None
    glow_path = os.path.join(render_dir, stem + "-glow.png")
    if os.path.exists(glow_path):
        glow = Image.open(glow_path).convert("RGBA").resize(size, Image.LANCZOS)
    return info, main, black, glow


def cut(info, image, frame, offset, path):
    """Crop one sprite's frame from a render, trim it, save it, and return its size and
    shift in tiles from the entity's centre."""
    gx0, gx1, gu0, gu1 = info["frame"]
    ppm = info["px_per_m"]
    tile_m = info["tile"]
    fx0, fx1, fu0, fu1 = frame
    ox, oy = offset
    box = (round((fx0 + ox - gx0) * ppm), round((gu1 - (fu1 + oy)) * ppm),
           round((fx1 + ox - gx0) * ppm), round((gu1 - (fu0 + oy)) * ppm))
    crop = image.crop(box)
    trim = crop.getchannel("A").point(lambda v: 255 if v > 2 else 0).getbbox()
    if trim is None:
        return None
    crop = crop.crop(trim)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    crop.save(path, optimize=True)
    # The entity's centre, the ground origin of the sprite's frame, in crop pixels.
    origin = ((0 - fx0) * ppm - trim[0], (fu1 - 0) * ppm - trim[1])
    centre = (crop.width / 2, crop.height / 2)
    shift = ((centre[0] - origin[0]) / TILE_PX, (centre[1] - origin[1]) / TILE_PX)
    return {"width": crop.width, "height": crop.height, "shift": [round(shift[0], 4), round(shift[1], 4)]}


data = {}
for stem, entity in (("chamber-blue", "vertex-chamber"), ("chamber-yellow", "end-station")):
    info, main, shadow, _ = load(stem)
    cell = info["cells"]["chamber"]
    base = f"graphics/entity/{entity}/{entity}"
    data[entity] = {
        "main": cut(info, main, cell["frame"], cell["offset"], os.path.join(mod_root, base + ".png")),
        "shadow": cut(info, shadow, cell["frame"], cell["offset"], os.path.join(mod_root, base + "-shadow.png")),
    }
    data[entity]["main"]["filename"] = base + ".png"
    data[entity]["shadow"]["filename"] = base + "-shadow.png"

info, main, shadow, _ = load("tubes")
data["beam-tube"] = {}
for name, cell in info["cells"].items():
    base = f"graphics/entity/beam-tube/{name.replace('_', '-')}"
    m = cut(info, main, cell["frame"], cell["offset"], os.path.join(mod_root, base + ".png"))
    s = cut(info, shadow, cell["frame"], cell["offset"], os.path.join(mod_root, base + "-shadow.png"))
    m["filename"] = base + ".png"
    s["filename"] = base + "-shadow.png"
    data["beam-tube"][name] = {"main": m, "shadow": s}

info, main, _, glow = load("lamps")
data["lamps"] = {}
for name, cell in info["cells"].items():
    base = f"graphics/entity/beam-tube/{name.replace('_', '-')}"
    m = cut(info, main, cell["frame"], cell["offset"], os.path.join(mod_root, base + ".png"))
    m["filename"] = base + ".png"
    lx, lu = cell["light"]
    data["lamps"][name] = {"main": m,
                           "light_offset": [round(lx / info["tile"], 4), round(-lu / info["tile"], 4)]}
    # The off lamp does not glow.
    if name != "lamp_off":
        g = cut(info, glow, cell["frame"], cell["offset"], os.path.join(mod_root, base + "-glow.png"))
        g["filename"] = base + "-glow.png"
        data["lamps"][name]["glow"] = g

for stem, entity in (("icon-chamber-blue", "vertex-chamber"), ("icon-chamber-yellow", "end-station"),
                     ("icon-tube", "beam-tube")):
    im = Image.open(os.path.join(render_dir, stem + ".png")).convert("RGBA")
    bbox = im.getchannel("A").point(lambda v: 255 if v > 2 else 0).getbbox()
    im = im.crop(bbox)
    side = max(im.size)
    square = Image.new("RGBA", (side, side), (0, 0, 0, 0))
    square.paste(im, ((side - im.width) // 2, (side - im.height) // 2))
    path = os.path.join(mod_root, f"graphics/icons/{entity}.png")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    square.resize((64, 64), Image.LANCZOS).save(path, optimize=True)


def lua(v, indent=""):
    if isinstance(v, dict):
        inner = indent + "  "
        items = [f"{inner}[{json.dumps(k)}] = {lua(v[k], inner)}" for k in sorted(v)]
        return "{\n" + ",\n".join(items) + "\n" + indent + "}"
    if isinstance(v, list):
        return "{" + ", ".join(lua(x) for x in v) + "}"
    if isinstance(v, str):
        return json.dumps(v)
    return repr(v)


with open(os.path.join(mod_root, "prototypes/sprite_data.lua"), "w") as f:
    f.write("-- Generated by art/ham-chamber/make_sprites.py from the Blender renders. Do not edit.\n")
    f.write("-- Sizes in pixels at 64 px a tile (scale 0.5); shifts in tiles from the entity's centre.\n")
    f.write("return " + lua(data) + "\n")
print("Wrote", len(data["beam-tube"]), "tube sprites,", len(data["lamps"]), "lamps, 2 chambers, 3 icons")
