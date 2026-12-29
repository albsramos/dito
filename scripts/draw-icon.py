#!/usr/bin/env python3
"""Draws the logo: threads of light on black, in the notch's own colours.

Writes Resources/icon.svg (the app) and site/icon.svg (browser tabs, with thicker threads).
"""
import math
from pathlib import Path

# Each thread keeps its place in the wave, so leaving some out doesn't change the shape.
THREADS = {0: "#FF6B4A", 1: "#FFBE5C", 2: "#5CD6FF", 3: "#FF8496", 4: "#FFF0D7"}
SHOWN = [0, 2, 4]


def threads(width, height, left=22.0, shown=SHOWN):
    defs = lines = ""
    span = 256 - 2 * left
    for k in shown:
        colour = THREADS[k]
        points = []
        for step in range(97):
            u = step / 96
            swell = math.sin(math.pi * u) ** 1.5
            points.append(f"{left + span * u:.1f},{128 + swell * height * math.sin(u * (8.4 + k * 1.5) + k * 0.8 + 0.4):.1f}")
        defs += (
            f'<linearGradient id="t{k}" gradientUnits="userSpaceOnUse" x1="{left}" y1="0" x2="{256 - left}" y2="0">'
            f'<stop offset="0" stop-color="{colour}" stop-opacity="0"/><stop offset=".22" stop-color="{colour}"/>'
            f'<stop offset=".78" stop-color="{colour}"/><stop offset="1" stop-color="{colour}" stop-opacity="0"/></linearGradient>')
        for stroke, opacity in ((width * 3.6, 0.1), (width * 2, 0.18), (width, 1)):
            lines += f'<polyline points="{" ".join(points)}" stroke="url(#t{k})" stroke-width="{stroke:.1f}" opacity="{opacity}"/>'
    return defs, f'<g fill="none" stroke-linejoin="round" style="mix-blend-mode:screen">{lines}</g>'


def svg(view, tile, art):
    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{view}"><defs>{art[0]}</defs>'
        f'<rect width="256" height="256" rx="{tile}" fill="#000"/>{art[1]}</svg>\n')


root = Path(__file__).resolve().parent.parent
# macOS leaves a margin around the tile: 824 of 1024 points.
(root / "Resources/icon.svg").write_text(svg("-31 -31 318 318", 57, threads(8.5, 66)))
(root / "site/icon.svg").write_text(svg("0 0 256 256", 57, threads(13, 76, left=12)))
