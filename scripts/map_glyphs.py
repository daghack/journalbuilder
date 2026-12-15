"""The library's map_marks glyphset, webapp/library/glyphsets/map_marks.json.

What lib/map draws a map's land with, pen-drawn as old engraved maps
are: mountains and hills, trees and pines, towns, cities and castles, marsh
tufts and sea waves, a compass rose and an off-map pointer. Glyphs are in
parts: `lines`, drawn in the pen they're given; `hatch`, a mountain's shaded
side; `fill` (and `fill_*`), laid flat (a tree's crown); and `mask`, a
closed outline that isn't drawn: what the glyph covers, so lib/map can cut
away what's behind it.

Mountains, hills and trees stand on their origin (the foot of the slope,
the foot of the trunk), and reach up to about -1; the rest are centred on
it. Several glyphs come in variants, which glyph names pick among.

    python3 scripts/map_glyphs.py [OUT_DIR]

Glyph units span about -1 to 1, y down, as every glyphset's do.
"""

import json
import math
import os
import random
import sys

from music_glyphs import line, ring, smooth


def lerp(a, b, t):
    return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)


def curve_points(a, b, sag, n=8):
    """Points from a to b bowing sideways by sag (of the length), toward the
    left of the way from a to b when sag is positive."""
    dx, dy = b[0] - a[0], b[1] - a[1]
    length = math.hypot(dx, dy)
    nx, ny = dy / length, -dx / length
    out = []
    for k in range(n + 1):
        t = k / n
        bow = math.sin(math.pi * t) * sag * length
        out.append((a[0] + dx * t + nx * bow, a[1] + dy * t + ny * bow))
    return out


def mountain(seed, width=0.8, height=1.0, lean=0.0, shoulder=True):
    """A peak: its flanks bowed in a little, a ridge from the top down its
    shaded right side, strokes of shade across that side, maybe a lower
    shoulder to one side."""
    r = random.Random(seed)
    top = (lean * width, -height)
    left = (-width, 0.0)
    right = (width * (0.9 + 0.15 * r.random()), 0.0)
    left_flank = curve_points(left, top, -0.06 - 0.04 * r.random())
    right_flank = curve_points(top, right, -0.05 - 0.03 * r.random())
    outline = left_flank + right_flank[1:]
    lines = [line(outline)]
    # The ridge: from the top down to the foot, right of the middle; the
    # face between it and the right flank in shade, strokes along it.
    ridge_end = (top[0] + width * (0.12 + 0.12 * r.random()), -height * 0.04)
    ridge = curve_points(top, ridge_end, 0.05, 6)
    lines.append(line(ridge))
    hatch = []
    dx, dy = right[0] - top[0], right[1] - top[1]
    length = math.hypot(dx, dy)
    d = (dx / length, dy / length)
    for k in range(4):
        t = 0.2 + 0.19 * k
        a = lerp(top, ridge_end, t)
        reach = -a[1] / d[1] * (0.4 + 0.2 * r.random())
        start = 0.06 * width
        hatch.append(line([(a[0] + d[0] * start, a[1] + d[1] * start), (a[0] + d[0] * reach, a[1] + d[1] * reach)]))
    mask = list(outline)
    if shoulder:
        # A lower peak behind one side.
        side = 1 if r.random() < 0.5 else -1
        foot = (side * width * 1.45, 0.0)
        knee = (side * width * 0.95, -height * (0.45 + 0.1 * r.random()))
        join = lerp(left if side < 0 else right, top, 0.42)
        if side > 0:
            sh = curve_points(join, knee, 0.05, 4) + curve_points(knee, foot, -0.05, 5)[1:]
            lines.append(line(sh))
            for k in range(1, 4):
                t = k / 4.2
                p = lerp(knee, foot, t)
                hatch.append(line([p, (p[0] - 0.12 * width, p[1] + 0.12 * height)]))
            mask = outline[:-1] + sh[1:] + [right]
        else:
            sh = curve_points(foot, knee, -0.05, 5) + curve_points(knee, join, 0.05, 4)[1:]
            lines.append(line(sh))
            mask = sh + outline[3:]
    return {"lines": "".join(lines), "hatch": "".join(hatch), "mask": ring(mask)}


def hill(seed):
    r = random.Random(seed)
    w = 0.85 + 0.1 * r.random()
    h = 0.42 + 0.08 * r.random()
    pts = []
    for k in range(13):
        t = k / 12
        x = -w + 2 * w * t
        pts.append((x, -h * math.sin(math.pi * t) ** 0.8))
    hatch = []
    for k in range(3):
        t = 0.62 + 0.1 * k
        x = -w + 2 * w * t
        y = -h * math.sin(math.pi * t) ** 0.8
        hatch.append(line([(x, y + 0.08), (x - 0.12, y + 0.08 + 0.22 * (1 - k * 0.2))]))
    return {"lines": line(pts), "hatch": "".join(hatch), "mask": ring(pts)}


def tree(seed):
    """A round crown on a short trunk, the crown laid flat."""
    r = random.Random(seed)
    rad = 0.3 + 0.05 * r.random()
    cy = -0.42 - rad
    pts = []
    n = 22
    for k in range(n):
        a = 2 * math.pi * k / n
        # A crown that narrows to a point at its foot, a little uneven.
        rr = rad * (1 + 0.06 * math.sin(3 * a + seed))
        x = rr * math.cos(a)
        y = rr * math.sin(a)
        if y > 0:
            x *= 1 - 0.55 * (y / rad) ** 1.5
            y *= 1.25
        pts.append((x, cy + y))
    crown = ring(pts)
    foot = cy + rad * 1.25
    trunk = line([(0.0, foot - 0.04), (0.0, 0.0)])
    return {"lines": trunk + crown, "fill": crown, "mask": ring(pts[: n // 2 + 1] + [(0.04, 0.0), (-0.04, 0.0)] + pts[n // 2 + 1:])}


def pine(seed):
    """A conifer: three tiers, each wider, laid flat."""
    r = random.Random(seed)
    tiers = []
    outline = []
    top = -1.0
    for k in range(3):
        y0 = top + k * 0.24
        y1 = y0 + 0.42
        w = 0.2 + 0.1 * k + 0.03 * r.random()
        tiers.append([(0.0, y0), (w, y1), (0.0, y1 - 0.06), (-w, y1)])
    fill = "".join(ring(t) for t in tiers)
    lines = fill + line([(0.0, -0.1), (0.0, 0.0)])
    w = tiers[-1][1][0]
    mask = ring([(0.0, top), (w, -0.1), (0.04, -0.1), (0.04, 0.0), (-0.04, 0.0), (-0.04, -0.1), (-w, -0.1)])
    return {"lines": lines, "fill": fill, "mask": mask}


def circle_points(c, rad, n=24):
    return [(c[0] + rad * math.cos(2 * math.pi * k / n), c[1] + rad * math.sin(2 * math.pi * k / n)) for k in range(n)]


def town():
    return {"lines": ring(circle_points((0, 0), 0.28)), "mask": ring(circle_points((0, 0), 0.3))}


def city():
    inner = ring(circle_points((0, 0), 0.14, 16))
    return {"lines": ring(circle_points((0, 0), 0.34)), "fill": inner, "mask": ring(circle_points((0, 0), 0.36))}


def castle():
    """Two towers and a wall between, crenellated, a gate in the wall."""
    lines = []
    for side in (-1, 1):
        x0, x1 = side * 0.62, side * 0.3
        a, b = min(x0, x1), max(x0, x1)
        crenel = [(a, 0.5), (a, -0.55)]
        steps = 3
        for k in range(steps):
            u0 = a + (b - a) * k / steps
            u1 = a + (b - a) * (k + 0.5) / steps
            u2 = a + (b - a) * (k + 1) / steps
            crenel += [(u0, -0.55), (u0, -0.68), (u1, -0.68), (u1, -0.55), (u2, -0.55)]
        crenel += [(b, -0.55), (b, 0.5)]
        lines.append(line(crenel))
    wall = [(-0.3, -0.25)]
    for k in range(4):
        u0 = -0.3 + 0.6 * k / 4
        u1 = -0.3 + 0.6 * (k + 0.5) / 4
        u2 = -0.3 + 0.6 * (k + 1) / 4
        wall += [(u0, -0.25), (u0, -0.36), (u1, -0.36), (u1, -0.25), (u2, -0.25)]
    lines.append(line(wall))
    lines.append(line([(-0.62, 0.5), (0.62, 0.5)]))
    gate = [(-0.12, 0.5), (-0.12, 0.18)] + [(0.12 * math.cos(math.pi - math.pi * k / 8), 0.18 - 0.12 * math.sin(math.pi * k / 8)) for k in range(9)] + [(0.12, 0.5)]
    lines.append(line(gate))
    mask = ring([(-0.62, 0.5), (-0.62, -0.68), (-0.3, -0.68), (-0.3, -0.36), (0.3, -0.36), (0.3, -0.68), (0.62, -0.68), (0.62, 0.5)])
    return {"lines": "".join(lines), "mask": mask}


def marsh(seed):
    r = random.Random(seed)
    lines = [line([(-0.5, 0.0), (0.5, 0.0)])]
    for k in range(5):
        x = -0.32 + 0.16 * k + 0.03 * (r.random() - 0.5)
        h = 0.22 + 0.18 * r.random() * (1 - abs(k - 2) / 3)
        lines.append(line([(x, -0.05), (x + 0.04 * (k - 2), -0.05 - h)]))
    return {"lines": "".join(lines)}


def wave(seed):
    r = random.Random(seed)
    pts = []
    for k in range(3):
        x0 = -0.6 + 0.4 * k
        pts += [(x0, 0.0), (x0 + 0.1, -0.1 - 0.03 * r.random()), (x0 + 0.2, 0.0)]
    pts.append((0.6, 0.0))
    return {"lines": smooth(pts)}


def compass():
    """Four long points and four short, each half laid flat, a ring and a
    diamond at the middle."""
    lines, fill = [], []
    for k in range(8):
        a = -math.pi / 2 + k * math.pi / 4
        long = k % 2 == 0
        reach = 1.0 if long else 0.58
        half = 0.13 if long else 0.1
        d = (math.cos(a), math.sin(a))
        n = (-d[1], d[0])
        tip = (d[0] * reach, d[1] * reach)
        base = 0.22 if long else 0.18
        side_a = (d[0] * base + n[0] * half, d[1] * base + n[1] * half)
        side_b = (d[0] * base - n[0] * half, d[1] * base - n[1] * half)
        lines.append(ring([(0, 0), side_a, tip, side_b]))
        lines.append(line([(d[0] * 0.4, d[1] * 0.4), tip]))
        # The shaded half, from the outer ring out.
        inner = 0.4
        t = (inner - base) / (reach - base) if reach > base else 0
        on_side = (side_b[0] + (tip[0] - side_b[0]) * t, side_b[1] + (tip[1] - side_b[1]) * t)
        if inner < reach:
            fill.append(ring([(d[0] * inner, d[1] * inner), tip, on_side]))
    lines.append(ring(circle_points((0, 0), 0.4, 32)))
    lines.append(ring(circle_points((0, 0), 0.34, 32)))
    lines.append(ring([(0, -0.2), (0.2, 0), (0, 0.2), (-0.2, 0)]))
    return {"lines": "".join(lines), "fill": "".join(fill), "mask": ring(circle_points((0, 0), 0.42, 32))}


def pointer():
    """A long diamond pointing left, a smaller one inside it."""
    outer = [(-1.0, 0.0), (-0.1, -0.16), (0.55, 0.0), (-0.1, 0.16)]
    inner = [(-0.72, 0.0), (-0.12, -0.08), (0.3, 0.0), (-0.12, 0.08)]
    return {"lines": ring(outer) + ring(inner) + line([(0.55, 0.0), (1.0, 0.0)]), "mask": ring(outer)}


GLYPHS = {
    "mountain": [mountain(1, 0.78, 1.0, 0.05), mountain(2, 0.7, 0.9, -0.08), mountain(3, 0.82, 1.05, 0.12), mountain(4, 0.7, 0.85, 0.0, False)],
    "peak": [mountain(5, 0.55, 1.0, 0.04, False), mountain(6, 0.5, 0.92, -0.06, False)],
    "hill": [hill(1), hill(2)],
    "tree": [tree(1), tree(2), tree(3)],
    "pine": [pine(1), pine(2)],
    "town": town(),
    "city": city(),
    "castle": castle(),
    "marsh": [marsh(1), marsh(2)],
    "wave": [wave(1), wave(2)],
    "compass": compass(),
    "pointer": pointer(),
}

if __name__ == "__main__":
    here = os.path.dirname(os.path.abspath(__file__))
    out_dir = sys.argv[1] if len(sys.argv) > 1 else os.path.join(here, "..", "webapp", "library", "glyphsets")
    out = os.path.join(out_dir, "map_marks.json")
    with open(out, "w") as f:
        json.dump({"glyphs": GLYPHS}, f, indent=1)
        f.write("\n")
    print("wrote", out)
