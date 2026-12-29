#!/usr/bin/env python3
"""Draws docs/banner.svg and its still version: the threads from RippleView, moving in a loop, for the README."""
from math import pi, sin
from pathlib import Path

WIDTH, HEIGHT, MIDDLE, TALL = 1200, 360, 180, 112
SECONDS, FRAMES, STEPS = 14, 40, 120
COLOURS = ["#ff6b4a", "#ffbe5c", "#5cd6ff", "#ff8496", "#fff0d7"]
# Whole turns in one loop, so the end meets the start.
TURNS = [2, 2, 3, 3, 4]


def shape(thread, frame):
    phase = 2 * pi * TURNS[thread] * frame / FRAMES + thread * 1.3
    points = []
    for step in range(STEPS + 1):
        u = step / STEPS
        y = MIDDLE + TALL * sin(pi * u) ** 2.2 * sin(u * (10 + thread * 2.6) + phase)
        points.append(f"{WIDTH * u:.0f} {y:.1f}")
    return "M" + "L".join(points)


def fade(name, colour, stops):
    marks = "".join(f'<stop offset="{at}" stop-color="{colour}" stop-opacity="{alpha}"/>' for at, alpha in stops)
    return f'<linearGradient id="{name}" gradientUnits="userSpaceOnUse" x2="{WIDTH}">{marks}</linearGradient>'


def banner(is_moving):
    defs = '<filter id="soft" x="-5%" y="-40%" width="110%" height="180%"><feGaussianBlur stdDeviation="7"/></filter>'
    glow = lines = ""
    for k, colour in enumerate(COLOURS):
        defs += fade(f"line{k}", colour, [(0, 0), (0.5, 1), (1, 0)])
        # The glow is strongest in the middle and gone before the ends.
        defs += fade(f"glow{k}", colour, [(0, 0), (0.15, 0.04), (0.32, 0.35), (0.5, 1), (0.68, 0.35), (0.85, 0.04), (1, 0)])
        frames = ";".join(shape(k, frame) for frame in range(FRAMES + 1))
        motion = f'<animate attributeName="d" dur="{SECONDS}s" repeatCount="indefinite" values="{frames}"/>' if is_moving else ""
        defs += f'<path id="t{k}" d="{shape(k, 0)}">{motion}</path>'
        glow += f'<use href="#t{k}" stroke="url(#glow{k})" stroke-width="7"/>'
        lines += f'<use href="#t{k}" stroke="url(#line{k})" stroke-width="3.2"/>'
    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {WIDTH} {HEIGHT}"><defs>{defs}</defs>'
        f'<rect width="{WIDTH}" height="{HEIGHT}" rx="28"/>'
        f'<g fill="none" stroke-linejoin="round"><g filter="url(#soft)">{glow}</g>{lines}</g></svg>\n')


docs = Path(__file__).parent.parent / "docs"
docs.joinpath("banner.svg").write_text(banner(is_moving=True))
# For people who've asked their computer for less motion.
docs.joinpath("banner-still.svg").write_text(banner(is_moving=False))
