"""
The circle that shows how far a part with a `radius` reaches (parts/README.md), such as the
geophone: a faint disc with a brighter rim, which the game stretches to size.

Usage: python3 -I art/parts/radius_circle.py MOD_ROOT
It writes graphics/parts/radius-circle.png.
"""

import os
import sys

from PIL import Image, ImageDraw

SIZE, SS = 512, 4   # pixels, and supersampling
big = SIZE * SS
im = Image.new("RGBA", (big, big), (90, 220, 200, 0))
ImageDraw.Draw(im).ellipse([0, 0, big - 1, big - 1], fill=(90, 220, 200, 28), outline=(90, 220, 200, 170), width=4 * SS)
im.resize((SIZE, SIZE), Image.LANCZOS).save(os.path.join(sys.argv[1], "graphics", "parts", "radius-circle.png"), optimize=True)
