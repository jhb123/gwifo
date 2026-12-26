"""
The ground over the tunnel, for the gw-tunnel tile (parts/tunnel.lua): KAGRA's arms run
inside Mount Ikenoyama, so what the player sees above a tunnel is the mountain, bare grey
rock with darker seams, scree, lichen and tufts of grass, not a floor. Run with plain
Python (numpy and Pillow), not Blender:

  python3 -I art/parts/tunnel_ground.py MOD_ROOT

or through just render-parts tunnel_ground, which runs it so because of TEXTURE below.

It writes graphics/parts/tunnel/ground.png: 8 variants of 512 by 512 pixels side by side, 64
pixels a tile, which the tile's material_background uses at scale 0.5 (prototypes/parts.lua),
as base landfill does. The game picks a variant for each 8 by 8 block of tiles and lays them
side by side, so every variant fades to one shared texture near its edges, and the blocks
join without a seam. The tile borrows landfill's soft edges where it meets other ground.
"""

import math
import os
import sys

import numpy as np
from PIL import Image

TEXTURE = True

root = sys.argv[1]
SIZE = 512          # one variant, 8 tiles of 64 px
VARIANTS = 8
BORDER = 48         # pixels over which each variant fades to the shared texture at its edges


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


def rock(seed):
    """One field of rock, as RGB floats."""
    rng = np.random.default_rng(seed)
    yy, xx = np.mgrid[0:SIZE, 0:SIZE]
    broad = fft_noise(rng, SIZE, 1.7)
    mid = fft_noise(rng, SIZE, 1.2)
    grit = fft_noise(rng, SIZE, 0.3)
    base = np.array([92, 90, 84], dtype=float)          # weathered granite-grey
    value = 1 + 0.16 * broad + 0.08 * mid + 0.07 * grit
    img = base[None, None, :] * value[:, :, None]
    # Seams: dark lines where the noise crosses zero, as joints in the rock.
    seams = np.exp(-(mid / 0.035) ** 2)
    img *= (1 - 0.35 * seams)[:, :, None]
    # A light edge just north-west of each seam, as the sun catches the step.
    lit = np.roll(np.roll(seams, -2, 0), -2, 1)
    img += (14 * lit * (1 - seams))[:, :, None]
    # Lichen and grass in the hollows: green-brown where the broad noise is low.
    moss = np.clip((-broad - 0.25) / 0.35, 0, 1) * np.clip(0.5 + grit, 0, 1)
    img = img * (1 - 0.45 * moss[:, :, None]) + np.array([64, 74, 44])[None, None, :] * 0.45 * moss[:, :, None]
    # Scree: scattered stones, each lit on its north-west and shaded on its south-east.
    for _ in range(260):
        cx, cy = rng.uniform(0, SIZE, 2)
        r = rng.uniform(1.5, 5)
        tone = rng.uniform(0.85, 1.25)
        d = np.sqrt(((xx - cx + SIZE / 2) % SIZE - SIZE / 2) ** 2 + ((yy - cy + SIZE / 2) % SIZE - SIZE / 2) ** 2)
        inside = d < r
        img[inside] *= tone
        shade = (d >= r) & (d < r + 1.5) & (((xx - cx) + (yy - cy)) > 0)
        img[shade] *= 0.8
    return img


shared = rock(1000)
# Weight of a variant's own rock: 1 inside, falling to 0 at its edges.
ramp = np.minimum(np.arange(SIZE), np.arange(SIZE)[::-1]) / BORDER
ramp = np.clip(ramp, 0, 1)
ramp = ramp * ramp * (3 - 2 * ramp)
own = np.minimum(ramp[:, None], ramp[None, :])[:, :, None]

variants = []
for v in range(VARIANTS):
    img = own * rock(2000 + v) + (1 - own) * shared
    variants.append(np.clip(img, 0, 255).astype(np.uint8))

strip = np.concatenate(variants, axis=1)
out = os.path.join(root, "graphics", "parts", "tunnel")
os.makedirs(out, exist_ok=True)
Image.fromarray(strip, "RGB").save(os.path.join(out, "ground.png"), optimize=True)
print("Wrote", os.path.join(out, "ground.png"))
