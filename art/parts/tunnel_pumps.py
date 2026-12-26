"""
The buried pump chambers (scripts/detector/tunnel_tubes.lua): what shows of a pump chamber in
a buried arm, a concrete access pad let into the ridge over the tube, flush with the ground,
with a steel manhole cover ringed in the pump's colour and a vent, so that the player can see
where each pump is and which kind it is, and walk over it. Run with plain Python (numpy and
Pillow), not Blender:

  python3 -I art/parts/tunnel_pumps.py MOD_ROOT

or through just render-parts tunnel_pumps, which runs it so because of TEXTURE below.

It writes graphics/entity/tunnel-tube/pump-<kind>-north-south.png and -east-west.png, drawn
at scale 0.5 on the ground under a buried pump by the script (prototypes/entities.lua). A
pump chamber is 2 tiles along the beam and 3 across, and the ridge of art/parts/tunnel_tube.py
runs through it along the beam. The sun is in the north-west.
"""

import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import tunnel_tube as tt  # noqa: E402

TEXTURE = True

T = tt.T
# The colour of each pump's ring, as on its surface chamber.
KINDS = {
    "turbo": (222, 120, 30),
    "ion": (50, 110, 210),
    "cryo": (150, 215, 240),
    "tsp": (200, 110, 60),
    "neg": (215, 175, 50),
}


def rounded_box(xx, yy, hw, hh, r):
    """Signed distance from a rounded box centred on the origin: negative inside."""
    qx, qy = np.abs(xx) - (hw - r), np.abs(yy) - (hh - r)
    out = np.sqrt(np.maximum(qx, 0) ** 2 + np.maximum(qy, 0) ** 2)
    return out + np.minimum(np.maximum(qx, qy), 0) - r


def lit_edge(sdf, width):
    """A bevel's light: + on edges facing the north-west sun, - on the others, within width."""
    gy, gx = np.gradient(sdf)
    n = np.sqrt(gx * gx + gy * gy) + 1e-9
    facing = -(gx + gy) / (n * np.sqrt(2))
    return facing * np.clip(1 + sdf / width, 0, 1) * (sdf < 0)


def over(img, rgb, alpha):
    a = np.clip(alpha, 0, 1)[:, :, None]
    img[:, :, :3] = img[:, :, :3] * (1 - a) + np.array(rgb, dtype=float)[None, None, :] * a
    img[:, :, 3] = np.maximum(img[:, :, 3], 255 * a[:, :, 0])


def hatch(img, colour, along_x, seed):
    """The access pad, cover, ring and vent, drawn over img about its centre."""
    h, w = img.shape[:2]
    rng = np.random.default_rng(seed)
    yy, xx = np.mgrid[0:h, 0:w].astype(float)
    yy -= h / 2 - 0.5
    xx -= w / 2 - 0.5
    # The pad: 2.4 tiles across the beam, 1.6 along it.
    hw, hh = (0.8 * T, 1.2 * T) if along_x else (1.2 * T, 0.8 * T)
    pad = rounded_box(xx, yy, hw, hh, 8)
    over(img, (0, 0, 0), 0.35 * np.clip(1 - np.abs(pad - 2) / 4, 0, 1))          # its seam with the ground
    grain = rng.normal(0, 1, (h, w))
    concrete = np.stack([118 + 6 * grain, 116 + 6 * grain, 110 + 6 * grain], axis=2)
    a = np.clip(-pad, 0, 1)
    img[:, :, :3] = img[:, :, :3] * (1 - a[:, :, None]) + concrete * a[:, :, None]
    img[:, :, 3] = np.maximum(img[:, :, 3], 255 * a)
    edge = lit_edge(pad, 4)
    img[:, :, :3] += (40 * edge)[:, :, None]
    # The ring in the pump's colour, and the steel cover inside it.
    r = np.sqrt(xx * xx + yy * yy)
    over(img, colour, np.clip(39 - r, 0, 1) * np.clip(r - 31, 0, 1))
    cover = r - 30
    steel = 96 + 18 * ((np.floor((xx + yy) / 5) + np.floor((xx - yy) / 5)) % 2)
    over(img, (0, 0, 0), np.clip(1 - np.abs(cover) / 1.5, 0, 1) * 0.7)
    a = np.clip(-cover, 0, 1)
    img[:, :, :3] = img[:, :, :3] * (1 - a[:, :, None]) + np.stack([steel, steel + 2, steel + 6], axis=2) * a[:, :, None]
    img[:, :, :3] += (30 * lit_edge(cover, 3))[:, :, None]
    for sx in (-1, 1):
        slot = rounded_box(xx - sx * 15, yy, 6, 2, 2) if not along_x else rounded_box(xx, yy - sx * 15, 2, 6, 2)
        over(img, (30, 30, 32), np.clip(-slot, 0, 1))
    # The vent, in the pad's corner.
    vx, vy = (0.45 * T, -0.75 * T) if along_x else (0.75 * T, -0.45 * T)
    v = np.sqrt((xx - vx) ** 2 + (yy - vy) ** 2)
    over(img, (60, 62, 66), np.clip(10 - v, 0, 1))
    over(img, (25, 25, 28), np.clip(6 - v, 0, 1))
    img[:, :, :3] += (35 * lit_edge(v - 10, 3))[:, :, None]


def main(root):
    for k, (kind, colour) in enumerate(KINDS.items()):
        # Beam north to south: the ridge runs down the middle of a 3 by 2 tile chamber.
        ridge = tt.strip(10 + k, 2 * T, tt.ACROSS)                  # running left to right
        ns = np.zeros((2 * T, 3 * T + 2 * tt.MARGIN, 4))
        ns[:, (ns.shape[1] - tt.ACROSS) // 2:(ns.shape[1] + tt.ACROSS) // 2] = np.transpose(ridge, (1, 0, 2))[:, ::-1]
        hatch(ns, colour, False, k)
        tt.save(root, np.clip(ns, 0, 255), f"pump-{kind}-north-south")
        ew = np.zeros((3 * T + 2 * tt.MARGIN, 2 * T, 4))
        ew[(ew.shape[0] - tt.ACROSS) // 2:(ew.shape[0] + tt.ACROSS) // 2, :] = ridge
        hatch(ew, colour, True, k + 20)
        tt.save(root, np.clip(ew, 0, 255), f"pump-{kind}-east-west")
    print("Wrote the buried pumps' hatches")


if __name__ == "__main__":
    main(sys.argv[1])
