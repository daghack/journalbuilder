"""The library's music glyphset, webapp/library/glyphsets/music.json.

What music::staff engraves with, pen-drawn: clefs, accidentals, rests,
noteheads, flags, time signatures' digits and signs, and a few marks. Each
glyph is in parts: `lines`, drawn in the pen they're given, and `fill`,
laid flat (an outline inside another cuts a hole), for what a printer would
have inked solid (noteheads, a sharp's bars, rests).

Every glyph is drawn to one scale, so staff and glyphs agree: a staff space
(from one staff line to the next) is 0.2 glyph units, a glyph at scale S
having spaces S / 10 apart. Each glyph's origin is where music::staff puts
it: a clef's on its line (the treble clef's on G, the second line up; the
bass clef's on F, the fourth), an accidental's and a notehead's at its
pitch, a rest's on the middle line, a flag's at the end of its stem (flag_up
hangs from an up stem's top, flag_down rises from a down stem's foot), a
digit's in the middle of the two spaces it fills, and the fermata's at the
foot of its arc.

    python3 scripts/music_glyphs.py [OUT_DIR]

Glyph units span about -1 to 1, y down, as every glyphset's do.
"""

import json
import math
import os
import sys

SP = 0.2  # a staff space, in glyph units


def fmt(v):
    s = f"{v:.4f}".rstrip("0").rstrip(".")
    return "0" if s in ("-0", "") else s


def pt(p):
    return f"{fmt(p[0])} {fmt(p[1])}"


def ring(points):
    """A closed polygon."""
    return "M" + pt(points[0]) + "".join("L" + pt(p) for p in points[1:]) + "Z"


def line(points):
    """An open polyline."""
    return "M" + pt(points[0]) + "".join("L" + pt(p) for p in points[1:])


def smooth(points, closed=False):
    """A curve through the points (Catmull-Rom, as cubics)."""
    n = len(points)
    if closed:
        at = lambda i: points[i % n]
        segments = range(n)
    else:
        at = lambda i: points[max(0, min(n - 1, i))]
        segments = range(n - 1)
    out = "M" + pt(points[0])
    for i in segments:
        p0, p1, p2, p3 = at(i - 1), at(i), at(i + 1), at(i + 2)
        c1 = (p1[0] + (p2[0] - p0[0]) / 6, p1[1] + (p2[1] - p0[1]) / 6)
        c2 = (p2[0] - (p3[0] - p1[0]) / 6, p2[1] - (p3[1] - p1[1]) / 6)
        out += "C" + pt(c1) + " " + pt(c2) + " " + pt(p2)
    return out + ("Z" if closed else "")


def ellipse(c, rx, ry, turn=0.0, n=28):
    """An ellipse, turned (radians, clockwise on the page), as a polygon."""
    cos, sin = math.cos(turn), math.sin(turn)
    pts = []
    for k in range(n):
        a = 2 * math.pi * k / n
        x, y = rx * math.cos(a), ry * math.sin(a)
        pts.append((c[0] + x * cos - y * sin, c[1] + x * sin + y * cos))
    return ring(pts)


def bar(a, b, thick):
    """A solid bar from a to b, thick across."""
    dx, dy = b[0] - a[0], b[1] - a[1]
    length = math.hypot(dx, dy)
    nx, ny = -dy / length * thick / 2, dx / length * thick / 2
    return ring([(a[0] + nx, a[1] + ny), (b[0] + nx, b[1] + ny), (b[0] - nx, b[1] - ny), (a[0] - nx, a[1] - ny)])


def flipped(points):
    return [(x, -y) for (x, y) in points]


def turned(points):
    return [(-x, -y) for (x, y) in points]


# ---- clefs ----

def treble():
    """The G clef, its spiral round the G line (the origin)."""
    s = SP
    spiral = [(0.03, -0.03), (0.09, 0.03), (0.03, 0.1), (-0.08, 0.07), (-0.11, -0.05), (-0.02, -0.15),
              (0.15, -0.12), (0.23, 0.03), (0.17, 0.19), (0.0, 0.26), (-0.19, 0.2), (-0.27, 0.02),
              (-0.21, -0.2), (-0.06, -0.38), (0.08, -0.56), (0.12, -0.76), (0.06, -0.9), (-0.04, -0.86),
              (-0.08, -0.68), (-0.05, -0.36), (0.02, 0.08), (0.06, 0.44), (0.03, 0.6), (-0.06, 0.66), (-0.14, 0.6)]
    return {"lines": smooth(spiral), "fill": ellipse((-0.115, 0.575), 0.06, 0.055)}


def bass():
    """The F clef, its bulb and dots round the F line (the origin)."""
    curl = [(-0.17, 0.0), (-0.13, -0.13), (0.0, -0.2), (0.15, -0.15), (0.22, 0.0), (0.18, 0.17),
            (0.05, 0.31), (-0.1, 0.41), (-0.25, 0.47)]
    fill = ellipse((-0.165, 0.0), 0.058, 0.058) + ellipse((0.33, -0.1), 0.035, 0.035) + ellipse((0.33, 0.1), 0.035, 0.035)
    return {"lines": smooth(curl), "fill": fill}


# ---- accidentals ----

def sharp():
    lines = line([(-0.055, -0.3), (-0.055, 0.27)]) + line([(0.055, -0.27), (0.055, 0.3)])
    fill = bar((-0.14, -0.045), (0.14, -0.115), 0.08) + bar((-0.14, 0.115), (0.14, 0.045), 0.08)
    return {"lines": lines, "fill": fill}


def flat():
    lines = line([(-0.07, -0.42), (-0.07, 0.13)]) + smooth([(-0.07, 0.02), (0.02, -0.07), (0.11, -0.05), (0.08, 0.05), (-0.07, 0.13)])
    return {"lines": lines}


def natural():
    lines = line([(-0.06, -0.32), (-0.06, 0.1)]) + line([(0.06, -0.1), (0.06, 0.32)])
    fill = bar((-0.06, -0.05), (0.06, -0.09), 0.045) + bar((-0.06, 0.09), (0.06, 0.05), 0.045)
    return {"lines": lines, "fill": fill}


def double_sharp():
    r = 0.1
    lines = line([(-r, -r), (r, r)]) + line([(-r, r), (r, -r)])
    fill = "".join(ring([(x - 0.035, y - 0.035), (x + 0.035, y - 0.035), (x + 0.035, y + 0.035), (x - 0.035, y + 0.035)])
                   for x in (-r, r) for y in (-r, r))
    return {"lines": lines, "fill": fill}


# ---- rests, on the middle line ----

def rest_whole():
    return {"fill": ring([(-0.12, -0.2), (0.12, -0.2), (0.12, -0.1), (-0.12, -0.1)])}


def rest_half():
    return {"fill": ring([(-0.12, -0.1), (0.12, -0.1), (0.12, 0.0), (-0.12, 0.0)])}


def rest_quarter():
    lines = line([(-0.05, -0.31), (0.07, -0.17)]) + line([(-0.05, -0.03), (0.07, 0.11)]) \
        + smooth([(0.07, 0.11), (-0.03, 0.12), (-0.07, 0.2), (0.03, 0.3)])
    fill = bar((0.07, -0.17), (-0.05, -0.03), 0.06)
    return {"lines": lines, "fill": fill}


def rest_eighth():
    lines = smooth([(-0.07, -0.08), (0.0, -0.05), (0.09, -0.13)]) + line([(0.09, -0.13), (-0.01, 0.2)])
    return {"lines": lines, "fill": ellipse((-0.07, -0.11), 0.045, 0.045)}


def rest_sixteenth():
    lines = smooth([(-0.05, -0.08), (0.02, -0.05), (0.1, -0.13)]) + smooth([(-0.08, 0.12), (-0.01, 0.15), (0.06, 0.07)]) \
        + line([(0.1, -0.13), (-0.04, 0.32)])
    fill = ellipse((-0.05, -0.11), 0.042, 0.042) + ellipse((-0.08, 0.09), 0.042, 0.042)
    return {"lines": lines, "fill": fill}


# ---- noteheads, flags ----

def head():
    return {"fill": ellipse((0, 0), 0.125, 0.088, -0.35)}


def head_open():
    return {"fill": ellipse((0, 0), 0.125, 0.088, -0.35) + ellipse((0, 0), 0.1, 0.038, -0.62)}


def head_whole():
    return {"fill": ellipse((0, 0), 0.165, 0.1) + ellipse((0, 0), 0.085, 0.06, 1.0)}


FLAG = [(0.0, 0.0), (0.02, 0.1), (0.12, 0.17), (0.19, 0.28), (0.16, 0.44)]
FLAG_BACK = [(0.16, 0.44), (0.16, 0.31), (0.08, 0.22), (0.0, 0.17)]


def flag(front, back):
    """A flag: its front curve as lines, and laid flat between the front and
    its back, which runs from the front's end back to the stem."""
    tail = lambda points: smooth(points)[len("M" + pt(points[0])):]
    return {"lines": smooth(front), "fill": "M" + pt(front[0]) + tail(front) + tail(back) + "Z"}


def flag_up():
    return flag(FLAG, FLAG_BACK)


def flag_down():
    return flag(flipped(FLAG), flipped(FLAG_BACK))


# ---- time signatures ----

def common():
    outer = [(0.14, -0.13), (0.03, -0.19), (-0.1, -0.15), (-0.17, 0.0), (-0.1, 0.15), (0.03, 0.19), (0.14, 0.13)]
    return {"lines": smooth(outer), "fill": ellipse((0.13, -0.1), 0.035, 0.035)}


def cut():
    c = common()
    c["lines"] += line([(0.0, -0.3), (0.0, 0.3)])
    return c


DIGITS = {
    "0": [ellipse((0, 0), 0.12, 0.19)],
    "1": [line([(-0.07, -0.12), (0.02, -0.19), (0.02, 0.19)]), line([(-0.07, 0.19), (0.11, 0.19)])],
    "2": [smooth([(-0.12, -0.1), (-0.04, -0.18), (0.08, -0.17), (0.12, -0.07), (0.05, 0.04), (-0.13, 0.19)]), line([(-0.13, 0.19), (0.13, 0.19)])],
    "3": [smooth([(-0.12, -0.14), (0.0, -0.19), (0.11, -0.13), (0.08, -0.04), (-0.03, 0.0)]),
          smooth([(-0.03, 0.0), (0.1, 0.04), (0.13, 0.12), (0.03, 0.19), (-0.13, 0.15)])],
    "4": [line([(0.06, 0.19), (0.06, -0.19), (-0.14, 0.08), (0.14, 0.08)])],
    "5": [line([(0.12, -0.19), (-0.08, -0.19), (-0.1, -0.02)]),
          smooth([(-0.1, -0.02), (0.03, -0.05), (0.13, 0.04), (0.11, 0.15), (0.0, 0.19), (-0.12, 0.15)])],
    "6": [smooth([(0.1, -0.17), (0.0, -0.19), (-0.11, -0.08), (-0.13, 0.07), (-0.06, 0.18), (0.06, 0.18), (0.12, 0.08), (0.05, -0.01), (-0.06, 0.0), (-0.12, 0.07)])],
    "7": [line([(-0.13, -0.19), (0.13, -0.19), (-0.03, 0.19)])],
    "8": [ellipse((0, -0.1), 0.1, 0.09), ellipse((0, 0.09), 0.12, 0.1)],
    "9": [smooth(turned([(0.1, -0.17), (0.0, -0.19), (-0.11, -0.08), (-0.13, 0.07), (-0.06, 0.18), (0.06, 0.18), (0.12, 0.08), (0.05, -0.01), (-0.06, 0.0), (-0.12, 0.07)]))],
}


# ---- marks ----

def fermata():
    arc = [(-0.2, 0.0), (-0.15, -0.13), (0.0, -0.19), (0.15, -0.13), (0.2, 0.0)]
    return {"lines": smooth(arc), "fill": ellipse((0, -0.04), 0.035, 0.035)}


def coda():
    return {"lines": ellipse((0, 0), 0.13, 0.15) + line([(-0.24, 0), (0.24, 0)]) + line([(0, -0.26), (0, 0.26)])}


def accent():
    return {"lines": line([(-0.12, -0.06), (0.12, 0.0), (-0.12, 0.06)])}


GLYPHS = {
    "treble": treble(),
    "bass": bass(),
    "sharp": sharp(),
    "flat": flat(),
    "natural": natural(),
    "double_sharp": double_sharp(),
    "rest_whole": rest_whole(),
    "rest_half": rest_half(),
    "rest_quarter": rest_quarter(),
    "rest_eighth": rest_eighth(),
    "rest_sixteenth": rest_sixteenth(),
    "head": head(),
    "head_open": head_open(),
    "head_whole": head_whole(),
    "flag_up": flag_up(),
    "flag_down": flag_down(),
    "common": common(),
    "cut": cut(),
    "fermata": fermata(),
    "coda": coda(),
    "accent": accent(),
}
for digit, paths in DIGITS.items():
    GLYPHS[digit] = {"lines": "".join(paths)}

if __name__ == "__main__":
    here = os.path.dirname(os.path.abspath(__file__))
    out_dir = sys.argv[1] if len(sys.argv) > 1 else os.path.join(here, "..", "webapp", "library", "glyphsets")
    out = os.path.join(out_dir, "music.json")
    with open(out, "w") as f:
        json.dump({"glyphs": GLYPHS}, f, indent=1)
        f.write("\n")
    print("wrote", out)
