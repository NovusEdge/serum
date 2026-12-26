"""Render docs/readme/banner.gif: an ordered-dither flow field in Blood red with the serum wordmark.

Run from the repo root: python3 tools/readme_banner.py <OpenMono-Black.ttf> <OpenMono-Medium.ttf>
Needs numpy, Pillow and ffmpeg. The fonts come from github.com/anomalyco/openmono (OFL 1.1).
"""

import subprocess
import sys
import tempfile
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

W, H = 1280, 400
CELL = 4  # one dither cell is CELL x CELL output pixels, so the pattern survives GitHub's downscale
FRAMES, FPS = 60, 15
INK = np.array([0x0A, 0x0A, 0x0A], np.uint8)
BLOOD = np.array([0xDC, 0x1F, 0x3A], np.uint8)
PAPER = (0xF2, 0xF2, 0xF2)

BAYER8 = np.array([
    [0, 32, 8, 40, 2, 34, 10, 42], [48, 16, 56, 24, 50, 18, 58, 26],
    [12, 44, 4, 36, 14, 46, 6, 38], [60, 28, 52, 20, 62, 30, 54, 22],
    [3, 35, 11, 43, 1, 33, 9, 41], [51, 19, 59, 27, 49, 17, 57, 25],
    [15, 47, 7, 39, 13, 45, 5, 37], [63, 31, 55, 23, 61, 29, 53, 21],
]) / 64.0


def field(x, y, phase):
    # Every time term is a whole number of turns of `phase`, so frame FRAMES equals frame 0.
    c, s = np.cos(phase), np.sin(phase)
    wx = x + 0.55 * np.sin(1.7 * y + 2.0 * c) + 0.25 * np.sin(3.1 * y - s)
    wy = y + 0.45 * np.cos(1.3 * x - 2.0 * s) + 0.20 * np.cos(2.7 * x + c)
    v = np.sin(1.9 * wx + 0.8 * wy + phase) * np.cos(1.4 * wy - 0.6 * wx + 2 * c)
    return 0.5 + 0.5 * v


def frame(i, gx, gy, shade):
    phase = 2 * np.pi * i / FRAMES
    v = field(gx, gy, phase) * shade
    lit = v > np.tile(BAYER8, (gx.shape[0] // 8 + 1, gx.shape[1] // 8 + 1))[: gx.shape[0], : gx.shape[1]]
    rgb = np.where(lit[..., None], BLOOD, INK)
    return Image.fromarray(rgb).resize((W, H), Image.NEAREST)


def main(black_ttf, medium_ttf):
    gw, gh = W // CELL, H // CELL
    gx, gy = np.meshgrid(np.linspace(0, 7.0, gw), np.linspace(0, 7.0 * gh / gw, gh))
    # Fade the field out behind the wordmark on the left so the type stays legible.
    u = np.linspace(0, 1, gw)[None, :]
    shade = np.clip((u - 0.18) / 0.5, 0.12, 1.0) ** 1.4

    title = ImageFont.truetype(black_ttf, 150)
    tag = ImageFont.truetype(medium_ttf, 30)
    out = Path("docs/readme/banner.gif")
    out.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        for i in range(FRAMES):
            img = frame(i, gx, gy, shade)
            d = ImageDraw.Draw(img)
            d.text((72, 92), "serum", font=title, fill=PAPER)
            d.rectangle((78, 268, 78 + 46, 274), fill=tuple(BLOOD))
            d.text((78, 292), "WGSL SHADERS FOR BLOOD", font=tag, fill=PAPER)
            img.save(f"{tmp}/f{i:03d}.png")
        subprocess.run([
            "ffmpeg", "-v", "error", "-y", "-framerate", str(FPS), "-i", f"{tmp}/f%03d.png",
            "-filter_complex", "[0]split[a][b];[a]palettegen=max_colors=8:reserve_transparent=0[p];[b][p]paletteuse=dither=none",
            "-loop", "0", str(out),
        ], check=True)
    print(out, out.stat().st_size, "bytes")


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
