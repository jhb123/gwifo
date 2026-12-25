"""
The tunnel's floor texture, for the gw-tunnel tile (parts/tunnel.lua): dark shotcrete laid
over the rock, with grit, wet patches where water seeps through, a few cracks, and joints
between its slabs. Run with plain Python (numpy and Pillow), not Blender:

  python3 -I art/parts/tunnel_floor.py MOD_ROOT

or through just render-parts tunnel_floor, which runs it so because of TEXTURE below.

It writes graphics/parts/tunnel/floor.png: 8 variants of 512 by 512 pixels side by side, 64
pixels a tile, which the tile's material_background uses at scale 0.5 (prototypes/parts.lua),
as base concrete does. The game picks a variant for each 8 by 8 block of tiles, and variants
do not match at their edges, so the slab joints run along every variant's edges and hide the
seams, as they do on base concrete.
"""

import math
import os
import sys

import numpy as np
from PIL import Image

TEXTURE = True

root = sys.argv[1]
SIZE = 512          # one variant, 8 tiles of 64 px
SLAB = 256          # 4 tiles
VARIANTS = 8


def fft_noise(rng, size, power):
    """Noise that repeats every size pixels, with a 1/f^power spectrum, scaled to -1..1."""
    f = np.fft.fftfreq(size)
    fx, fy = np.meshgrid(f, f)
    r = np.sqrt(fx * fx + fy * fy)
    r[0, 0] = 1
    spectrum = (rng.normal(size=(size, size)) + 1j * rng.normal(size=(size, size))) / r ** power
    spectrum[0, 0] = 0
    n = np.real(np.fft.ifft2(spectrum))
    return n / np.abs(n).max()


def variant(seed):
    rng = np.random.default_rng(seed)
    base = np.array([74, 71, 67], dtype=float)      # damp shotcrete, a little brown from the rock
    broad = fft_noise(rng, SIZE, 1.6)               # blotches the size of a slab
    grit = fft_noise(rng, SIZE, 0.4)                # aggregate, pixel to pixel
    value = 1 + 0.07 * broad + 0.09 * grit
    # Each slab was poured on its own, a shade lighter or darker than its neighbours.
    yy, xx = np.mgrid[0:SIZE, 0:SIZE]
    slab = (yy // SLAB) * 2 + xx // SLAB
    shades = 1 + rng.uniform(-0.05, 0.05, size=4)
    value *= shades[slab]
    img = base[None, None, :] * value[:, :, None]
    # Wet patches: where water seeps through, the floor is darker and a little blue.
    wet = fft_noise(rng, SIZE, 2.0)
    wet = np.clip((wet - 0.3) / 0.5, 0, 1)
    img *= (1 - 0.14 * wet)[:, :, None]
    img[:, :, 2] += 4 * wet
    # Pebbles of rock in the shotcrete.
    for _ in range(140):
        cx, cy = rng.uniform(0, SIZE, 2)
        r = rng.uniform(1.2, 3.5)
        tone = rng.uniform(0.75, 1.25)
        mask = ((xx - cx) ** 2 + (yy - cy) ** 2) < r * r
        img[mask] *= tone
    # Hairline cracks: a few random walks.
    for _ in range(2):
        x, y = rng.uniform(16, SIZE - 16, 2)
        a = rng.uniform(0, 2 * math.pi)
        for _ in range(int(rng.uniform(60, 160))):
            a += rng.normal(0, 0.12)
            x, y = x + math.cos(a), y + math.sin(a)
            if 3 < x < SIZE - 3 and 3 < y < SIZE - 3:
                img[int(y), int(x)] *= 0.75
    # The joints between slabs, on every slab edge and so on every variant edge.
    for k in range(0, SIZE + 1, SLAB):
        for d, shade in ((0, 0.55), (1, 0.7), (-1, 0.7), (2, 0.85), (-2, 0.85)):
            i = (k + d) % SIZE
            img[i, :, :] *= shade
            img[:, i, :] *= shade
    return np.clip(img, 0, 255).astype(np.uint8)


strip = np.concatenate([variant(100 + v) for v in range(VARIANTS)], axis=1)
out = os.path.join(root, "graphics", "parts", "tunnel")
os.makedirs(out, exist_ok=True)
Image.fromarray(strip, "RGB").save(os.path.join(out, "floor.png"), optimize=True)
print("Wrote", os.path.join(out, "floor.png"))
