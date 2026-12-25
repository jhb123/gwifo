"""Draw the chirp of a compact binary inspiral for the Tips and Tricks entry of 1.4.

The strain of GW150914's black holes, of 36 and 29 solar masses, in their last 0.2 s, to leading
(Newtonian) order: the frequency rises as (t_c - t)^(-3/8) and the amplitude as its
two-thirds power, until they merge. Run with `python3 art/tips/chirp.py`; it writes
graphics/tips/chirp.png.
"""

import pathlib

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np

G, C, MSUN = 6.674e-11, 2.998e8, 1.989e30
m1, m2 = 36 * MSUN, 29 * MSUN
mc = (m1 * m2) ** 0.6 / (m1 + m2) ** 0.2  # chirp mass
k = (5 / 256) ** (3 / 8) / np.pi * (G * mc / C**3) ** (-5 / 8)

t = np.linspace(-0.2, -0.004, 20000)  # seconds before the merger
tau = -t
f = k * tau ** (-3 / 8)  # gravitational-wave frequency
phase = -2 * np.pi * 8 / 5 * k * tau ** (5 / 8)
h = f ** (2 / 3) * np.cos(phase)
h /= np.abs(h).max()

fig, ax = plt.subplots(figsize=(4.0, 2.0), dpi=100)
fig.patch.set_facecolor("#242324")
ax.set_facecolor("#242324")
ax.plot(t * 1000, h, color="#ffe6c0", lw=1.4)
ax.axvline(0, color="#ff9f1c", lw=2.5)
ax.text(-4, 1.17, "merger", color="#ff9f1c", ha="right", fontsize=10, fontweight="bold")
ax.set_xlim(-200, 6)
ax.set_ylim(-1.15, 1.45)
ax.set_xlabel("time before merger (ms)", color="#d0d0d0", fontsize=9)
ax.set_ylabel("strain", color="#d0d0d0", fontsize=9)
ax.set_yticks([])
ax.tick_params(colors="#d0d0d0", labelsize=8)
for side in ax.spines.values():
    side.set_color("#808080")
fig.tight_layout(pad=0.4)
out = pathlib.Path(__file__).resolve().parents[2] / "graphics" / "tips" / "chirp.png"
fig.savefig(out, facecolor=fig.get_facecolor())
print("wrote", out)
