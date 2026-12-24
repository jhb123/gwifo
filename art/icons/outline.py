"""
A dark outline round an icon, so that its shape stands out on the red, yellow, tan and
green slots that the game draws icons on (check_icons.py). finish_icons.py and
make_sprites.py put it on every icon they write.
"""

from PIL import Image, ImageFilter

COLOUR = (14, 16, 22)
OPACITY = 0.85


def outline(im, radius):
    """im with a soft dark band radius pixels wide round its opaque parts."""
    a = im.getchannel("A")
    size = 2 * round(radius) + 1
    grown = a.filter(ImageFilter.MaxFilter(size)).filter(ImageFilter.GaussianBlur(radius / 3))
    band = Image.new("RGBA", im.size, COLOUR + (0,))
    band.putalpha(grown.point(lambda v: round(v * OPACITY)))
    band.alpha_composite(im)
    return band
