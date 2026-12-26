"""
The buried beam tube, gw-tunnel-tube (scripts/detector/tunnel_tubes.lua): what shows of an
arm that runs inside the mountain, a low ridge of crushed stone over the tunnel with a
darker crown of packed gravel, so that the arm can be traced across the rock. Run with plain
Python (numpy and Pillow), not Blender:

  python3 -I art/parts/tunnel_tube.py MOD_ROOT

or through just render-parts tunnel_tube, which runs it so because of TEXTURE below.

It writes graphics/entity/tunnel-tube/east-west.png, north-south.png and alone.png, one tile
of 64 px with a soft margin on each side, drawn on the ground by the entity's pictures at
scale 0.5 (prototypes/entities.lua). Along its arm the strip repeats every tile, so a run of
them joins without a seam. The sun is in the north-west, as in the game's art: the ridge is
lit on that side and shaded on the other.
"""

import os
import sys

import numpy as np
from PIL import Image

TEXTURE = True

T = 64              # a tile
MARGIN = 28         # soft edge beyond the tile on each side of the strip


def periodic_noise(rng, shape, power):
    """Noise that repeats over the array, with a 1/f^power spectrum, scaled to -1..1."""
    fy = np.fft.fftfreq(shape[0])[:, None]
    fx = np.fft.fftfreq(shape[1])[None, :]
    r = np.sqrt(fx * fx + fy * fy)
    r[0, 0] = 1
    spec = (rng.normal(size=shape) + 1j * rng.normal(size=shape)) / r ** power
    spec[0, 0] = 0
    n = np.real(np.fft.ifft2(spec))
    return n / np.abs(n).max()


def strip(seed, along, across):
    """A strip `along` pixels long, repeating along its length, and `across` wide, as RGBA
    floats, running left to right with the sun from the top (north)."""
    rng = np.random.default_rng(seed)
    v = np.linspace(-1, 1, across)[:, None] * np.ones((1, along))   # -1 north edge .. 1 south edge
    half = T / 2 / (across / 2)                                      # the tile's half width, in v
    grit = periodic_noise(rng, (across, along), 0.35)
    lumps = periodic_noise(rng, (across, along), 1.4)
    # Height of the ridge: a rounded bank across the tile, lumpy along it.
    h = np.clip(1 - (np.abs(v) / (half * 1.05)) ** 2, 0, 1) * (1 + 0.15 * lumps)
    slope = np.gradient(h, axis=0)                                   # + going south
    light = 1 + 0.2 * slope / max(1e-6, np.abs(slope).max())   # lit north face, shaded south
    base = np.array([112, 107, 96], dtype=float)                     # crushed stone, a little paler than the rock
    crown = np.array([84, 79, 70], dtype=float)                      # packed gravel on top
    c = np.exp(-(v / (half * 0.33)) ** 2)[:, :, None]
    rgb = (base * (1 - c) + crown * c) * (light * (1 + 0.16 * grit + 0.06 * lumps))[:, :, None]
    # Pebbles along the crown.
    for _ in range(14):
        x, y = rng.integers(0, along), rng.normal(0, across * 0.07) + across / 2
        for dx in range(-2, 3):
            for dy in range(-2, 3):
                if dx * dx + dy * dy <= 4:
                    yy = int(y + dy)
                    if 0 <= yy < across:
                        rgb[yy, (x + dx) % along] *= 0.75 if dy > 0 else 1.15
    # Soft edges: opaque over the tile, fading into the rock beyond it.
    a = np.clip((1 - np.abs(v)) / (1 - half * 0.5), 0, 1) ** 2 * np.clip(0.75 + 0.5 * lumps, 0, 1)
    return np.concatenate([np.clip(rgb, 0, 255), (255 * a)[:, :, None]], axis=2)


def save(root, img, name):
    out = os.path.join(root, "graphics", "entity", "tunnel-tube")
    os.makedirs(out, exist_ok=True)
    Image.fromarray(img.astype(np.uint8), "RGBA").save(os.path.join(out, name + ".png"), optimize=True)


ACROSS = T + 2 * MARGIN


def main(root):
    save(root, strip(1, T, ACROSS), "east-west")
    # North to south: the same ridge turned, with the sun from the west, so lit on its west face.
    ns = strip(2, T, ACROSS)
    save(root, np.transpose(ns, (1, 0, 2))[:, ::-1], "north-south")
    # A buried tube alone: a round mound.
    yy, xx = np.mgrid[0:ACROSS, 0:ACROSS]
    d = np.sqrt((xx - ACROSS / 2) ** 2 + (yy - ACROSS / 2) ** 2) / (ACROSS / 2)
    lone = strip(3, ACROSS, ACROSS)
    lone[:, :, 3] = 255 * np.clip((1 - d) / (1 - T / ACROSS * 0.5), 0, 1) ** 2
    save(root, lone, "alone")
    print("Wrote the buried tube's strips")


if __name__ == "__main__":
    main(sys.argv[1])
