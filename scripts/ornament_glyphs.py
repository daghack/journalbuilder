"""The library's ornaments glyphset, webapp/library/glyphsets/ornaments.json.

Pieces of a printed book's ornament, each a glyph in parts: `fill`, laid
flat (rings inside rings cut holes, so a woodcut's black ground carries its
white shapes, and a shape inside a hole is black again), and `lines`, its
outlines drawn over the fill so its edges stay crisp in the pen they're
drawn in. Tiles are made to repeat: a band's tile is twice as long as it is
broad, and its lines leave out its ends, where the next tile carries on.

    python3 scripts/ornament_glyphs.py [OUT_DIR]

Glyph units span -1 to 1, y down, as every glyphset's do.
"""

import math
import os
import sys

from glyph_curves import fit, spline, write_glyphset

K = 0.5522847498  # a quarter circle's cubic handles


def fmt(v):
    s = f"{v:.3f}".rstrip("0").rstrip(".")
    return "0" if s in ("-0", "") else s


def pt(p):
    return f"{fmt(p[0])} {fmt(p[1])}"


def ring(points):
    """A closed polygon."""
    return "M" + pt(points[0]) + "".join("L" + pt(p) for p in points[1:]) + "Z"


def line(points):
    """An open polyline."""
    return "M" + pt(points[0]) + "".join("L" + pt(p) for p in points[1:])


def curves(*runs, closed=True):
    """A smooth curve through each run of points, end to end, with a corner
    where one run ends and the next begins; a run that ends where it starts
    has no corner there. In as few cubics as keep within a thousandth of it:
    a pen's jitter moves every point of a path, so a stroke drawn as many
    short pieces comes out kinked."""
    out = "M" + pt(runs[0][0])
    for run in runs:
        loop = run[0] == run[-1]
        for _, a, b, end in fit(spline(run, loop), 0.001, loop):
            out += f"C{pt(a)} {pt(b)} {pt(end)}"
    return out + ("Z" if closed else "")


def circle(c, r, ry=None):
    """A circle (or an ellipse) as four cubics."""
    ry = r if ry is None else ry
    x, y = c
    k, ky = K * r, K * ry
    return (f"M{pt((x + r, y))}"
            f"C{pt((x + r, y + ky))} {pt((x + k, y + ry))} {pt((x, y + ry))}"
            f"C{pt((x - k, y + ry))} {pt((x - r, y + ky))} {pt((x - r, y))}"
            f"C{pt((x - r, y - ky))} {pt((x - k, y - ry))} {pt((x, y - ry))}"
            f"C{pt((x + k, y - ry))} {pt((x + r, y - ky))} {pt((x + r, y))}Z")


def square(h, c=(0.0, 0.0), hy=None):
    hy = h if hy is None else hy
    x, y = c
    return ring([(x - h, y - hy), (x + h, y - hy), (x + h, y + hy), (x - h, y + hy)])


def polar(r, a, c=(0.0, 0.0)):
    return (c[0] + r * math.cos(a), c[1] + r * math.sin(a))


def lens(a, r0, r1, half, c=(0.0, 0.0), n=14):
    """A petal: pointed at r0 and r1 along angle a, `half` wide at its
    widest, a little past its middle."""
    left, right = [], []
    for i in range(n + 1):
        t = i / n
        r = r0 + (r1 - r0) * t
        w = half * math.sin(math.pi * t) ** 0.9 * (1.0 + 0.25 * math.sin(math.pi * t - 0.6))
        p = polar(r, a, c)
        nx, ny = -math.sin(a), math.cos(a)
        left.append((p[0] + nx * w, p[1] + ny * w))
        right.append((p[0] - nx * w, p[1] - ny * w))
    return left + right[::-1][1:-1]


def tadpole(spine, width, n=18):
    """A comma: a round head at the spine's start, tapering to its end.
    `spine` is a function of t in 0..1."""
    pts = [spine(i / n) for i in range(n + 1)]
    left, right = [], []
    for i, p in enumerate(pts):
        q = pts[min(i + 1, n)] if i < n else p
        o = pts[max(i - 1, 0)] if i > 0 else p
        dx, dy = q[0] - o[0], q[1] - o[1]
        d = math.hypot(dx, dy) or 1.0
        nx, ny = -dy / d, dx / d
        w = width * (1.0 - i / n) ** 0.75
        left.append((p[0] + nx * w, p[1] + ny * w))
        right.append((p[0] - nx * w, p[1] - ny * w))
    # the head: a half circle round the start, from the right side to the left
    p0, p1 = pts[0], pts[1]
    a = math.atan2(p1[1] - p0[1], p1[0] - p0[0])
    head = [polar(width, a + math.pi / 2 + math.pi * k / 10, p0) for k in range(1, 10)]
    return left + right[::-1] + head[::-1]


def spiral_points(c, r, turns, start, sign=1.0, n=40):
    return [polar(r * (0.12 + 0.88 * i / n), start + sign * turns * 2 * math.pi * i / n, c) for i in range(n + 1)][::-1]


def frame_band():
    """A tile's white frame line: a hole and the black inside it."""
    return [square(0.9), square(0.84)]


def tile_lines():
    return [square(0.98), square(0.9), square(0.84)]


def rosette_tile():
    rings = [square(0.98)] + frame_band()
    petals = [ring(lens(k * math.pi / 4, 0.3, 0.76, 0.13)) for k in range(8)]
    dots = [circle(polar(0.62, math.pi / 8 + k * math.pi / 4), 0.045) for k in range(8)]
    corners = [circle((sx * 0.68, sy * 0.68), 0.07) for sx in (-1, 1) for sy in (-1, 1)]
    centre = [circle((0, 0), 0.24), circle((0, 0), 0.11)]
    fill = rings + petals + dots + corners + centre
    return {"fill": "".join(fill), "lines": "".join(tile_lines() + petals + centre + corners)}


def cross_tile():
    rings = [square(0.98)] + frame_band()
    cross = "M" + pt((0.12, -0.1))
    for k in range(4):
        def turned(*points):
            return " ".join(pt(polar(math.hypot(x, y), math.atan2(y, x) + k * math.pi / 2)) for x, y in points)
        # out along the arm's one side, across its flared end, back along the
        # other to where the next arm starts
        cross += "C" + turned((0.571, -0.123), (0.629, -0.204), (0.74, -0.36))
        cross += "L" + turned((0.66, 0)) + "L" + turned((0.74, 0.36))
        cross += "C" + turned((0.634, 0.21), (0.549, 0.096), (0.1, 0.12))
    cross += "Z"
    lozenge = ring([(0, -0.16), (0.16, 0), (0, 0.16), (-0.16, 0)])
    corners = []
    for sx in (-1, 1):
        for sy in (-1, 1):
            corners += [circle((sx * 0.62, sy * 0.62), 0.11), circle((sx * 0.62, sy * 0.62), 0.045)]
    fill = rings + [cross, lozenge] + corners
    return {"fill": "".join(fill), "lines": "".join(tile_lines() + [cross, lozenge] + corners[::2])}


def scroll_band():
    """A band's tile, 2 by 1: a ring with a dot in it, commas curling away
    from it, and half rings at its ends that the next tiles' complete."""
    ground = square(1.0, hy=0.5)
    disc = [circle((0, 0), 0.34), circle((0, 0), 0.2), circle((0, 0), 0.075)]
    ends = []
    for s in (-1, 1):
        half = [(s * 1.0, -0.3)] + [polar(0.3, math.pi / 2 * (1 + s) + s * (-math.pi / 2 + math.pi * k / 16), (s * 1.0, 0)) for k in range(17)]
        ends.append(ring(half))
    commas = []
    for sx in (-1, 1):
        for sy in (-1, 1):
            def spine(t, sx=sx, sy=sy):
                a = math.pi * 0.1 + 1.1 * math.pi * t
                return (sx * (0.6 - 0.13 * math.cos(a) - 0.12 * t), sy * (0.2 + 0.16 * math.sin(a) * (1 - 0.3 * t)))
            commas.append(ring(tadpole(spine, 0.08)))
    dots = [circle((0, s * 0.43), 0.035) for s in (-1, 1)]
    fill = [ground] + disc + ends + commas + dots
    edges = [line([(-1, -0.5), (1, -0.5)]), line([(-1, 0.5), (1, 0.5)])]
    return {"fill": "".join(fill), "lines": "".join(edges + disc[:2] + commas)}


def scroll_corner():
    """A corner's square: a ring holding a four-petalled flower, commas
    curling round it from the corners."""
    ground = square(0.98)
    rings = [circle((0, 0), 0.62), circle((0, 0), 0.5)]
    petals = [ring(lens(math.pi / 4 + k * math.pi / 2, 0.1, 0.44, 0.12)) for k in range(4)]
    centre = circle((0, 0), 0.06)
    # a pinwheel: each corner's comma sweeps the same way round the ring
    commas = []
    for k in range(4):
        a0 = math.pi / 4 + k * math.pi / 2
        commas.append(ring(tadpole(lambda t, a0=a0: polar(0.94 - 0.18 * t, a0 + 0.8 * t), 0.1)))
    fill = [ground] + rings + petals + [centre] + commas
    return {"fill": "".join(fill), "lines": "".join([ground] + rings + petals + commas)}


def leaf(base, a, length, half):
    """A pointed leaf from base along angle a (y down: -pi/2 is up)."""
    return lens(a, 0.0, length, half, base, n=16)


def leaf_spray():
    """Five leaves fanned up from a stem's foot, a printer's fleuron."""
    foot = (0.0, 0.9)
    leaves, ribs, stems = [], [], []
    for k, (da, length) in enumerate([(-1.05, 0.62), (-0.52, 0.8), (0.0, 0.95), (0.52, 0.8), (1.05, 0.62)]):
        a = -math.pi / 2 + da
        base = polar(0.16, a, foot)
        leaves.append(ring(leaf(base, a, length, 0.15)))
        ribs.append(line([base, polar(length * 0.82, a, base)]))
        stems.append(line([foot, base]))
    curls = [line(spiral_points((s * 0.22, 0.86), 0.09, 1.1, math.pi if s < 0 else 0.0, -s)) for s in (-1, 1)]
    return {"fill": "".join(leaves), "lines": "".join(leaves + ribs + stems + curls)}


def leaf_band():
    """A band's tile, 2 by 1: a stem waving through it, a leaf above and a
    leaf below; tile after tile, a running vine."""
    stem = [(x / 20 * 2 - 1, 0.16 * math.sin(math.pi * (x / 20 * 2 - 1))) for x in range(21)]
    up = leaf((-0.5, 0.16 * math.sin(-0.5 * math.pi)), -math.pi / 2 - 0.55, 0.42, 0.11)
    down = leaf((0.5, 0.16 * math.sin(0.5 * math.pi)), math.pi / 2 - 0.55, 0.42, 0.11)
    curls = [line(spiral_points((-0.05, -0.28), 0.1, 1.0, 0.0, 1.0)), line(spiral_points((0.95, 0.28), 0.1, 1.0, math.pi, 1.0))]
    return {"fill": "".join([ring(up), ring(down)]), "lines": "".join([line(stem), ring(up), ring(down)] + curls)}


def bead():
    """A bead: a black oval with a light eye, for a chain of them."""
    outer, inner = circle((0, 0), 0.86, 0.6), circle((0, 0), 0.46, 0.26)
    return {"fill": outer + inner, "lines": outer + inner}


def rosette():
    """Eight petals in outline round a black heart, dots between their tips."""
    petals = [ring(lens(k * math.pi / 4, 0.26, 0.96, 0.17)) for k in range(8)]
    heart = circle((0, 0), 0.2)
    dots = [circle(polar(0.8, math.pi / 8 + k * math.pi / 4), 0.06) for k in range(8)]
    return {"fill": heart + "".join(dots), "lines": "".join(petals) + heart}


def fleuron():
    """A hedera leaf, heart-shaped, its stalk curling up and over."""
    heart = []
    for i in range(201):
        t = math.pi * i / 100
        x = 16 * math.sin(t) ** 3
        y = -(13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t))
        heart.append((x / 22, y / 22 + 0.2))
    heart = curves(heart[:101], heart[100:])
    vein = lens(math.pi / 2, -0.05, 0.62, 0.035, (0.0, 0.0))
    vein = curves(vein[:15], vein[14:] + vein[:1])
    # up and over to the middle of its curl, then out round it
    curl = curves(spiral_points((-0.42, -0.62), 0.24, 1.25, 0.0, 1.0)[::-1], closed=False)
    stalk = "M0 -0.16C0.008 -0.412 -0.122 -0.565 " + curl[1:]
    return {"fill": heart + vein, "lines": heart + stalk}


def corner_curl():
    """A corner in outline: two rules turning the corner, a curl inside."""
    outer = line([(1.0, -0.92), (-0.92, -0.92), (-0.92, 1.0)])
    inner = line([(1.0, -0.72), (-0.72, -0.72), (-0.72, 1.0)])
    curl = line(spiral_points((-0.3, -0.3), 0.26, 1.3, math.pi * 1.25, 1.0))
    return {"fill": circle((-0.3, -0.3), 0.06), "lines": outer + inner + curl}


GLYPHS = {
    "rosette_tile": rosette_tile(),
    "cross_tile": cross_tile(),
    "scroll_band": scroll_band(),
    "scroll_corner": scroll_corner(),
    "leaf_spray": leaf_spray(),
    "leaf_band": leaf_band(),
    "bead": bead(),
    "rosette": rosette(),
    "fleuron": fleuron(),
    "corner_curl": corner_curl(),
}

if __name__ == "__main__":
    here = os.path.dirname(os.path.abspath(__file__))
    out_dir = sys.argv[1] if len(sys.argv) > 1 else os.path.join(here, "..", "webapp", "library", "glyphsets")
    out = os.path.join(out_dir, "ornaments.json")
    write_glyphset(out, {"glyphs": GLYPHS})
    print("wrote", out)
