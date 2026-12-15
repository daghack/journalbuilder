#!/usr/bin/env python3
"""Builds the library's book scripts, webapp/library/glyphsets/:
lang_liturgy.json, the twelve liturgy glyphs of a book of rites, blackletter
capitals made strange; missal_runes.json, twenty-five runes of a missal;
missal_materials.json, thirteen marks for the materials of its rites, as a
brush writes them; eldritch_display.json, a tall display hand of stems,
rings and stacked boxes; and eldritch_cursive.json, a cursive cipher hand
that joins up. Their style files (styles/NAME.json) give each its pen, and
the symbol sets of the same names (symbolsets/NAME.json) name the liturgy
glyphs, the runes and the materials.

Run with a directory to write them there instead.

Each glyph is its strokes, in the order a pen writes them. A stroke is a
list of points the pen passes through; a "|" after a point makes a corner
there (`poly` puts one at every point). Points are in units of the
script's own, y up, the baseline at 0; each script says how its units are
placed in the glyph box. The liturgy glyphs, runes and materials are drawn
for the Fraktur brush's flat nib, as the blackletter faces are: the
strokes are the nib's centre's path, and the weight comes from the brush.
The keys a script's glyphs go under are letters, so a line of text writes
them; the symbol sets give their names."""

import math
import os
import sys

from glyph_curves import path, write_glyphset


def poly(*points):
	"""A stroke with a corner at every point."""
	out = []
	for p in points:
		if out:
			out.append("|")
		out.append(p)
	return out


def dot(x, y, d=0.05):
	"""A nib's dot: a short stroke down to the right."""
	return [(x - d / 2, y + d / 2), (x + d / 2, y - d / 2)]


def ring(x, y, r):
	"""A small closed circle."""
	pts = [(x + r * math.cos(2 * math.pi * k / 8 + math.pi / 2), y + r * math.sin(2 * math.pi * k / 8 + math.pi / 2)) for k in range(8)]
	return pts + [pts[0]]


# ---- the liturgy glyphs ----
#
# Twelve blackletter capitals made strange, each a word of power: a P with
# a bar run through it, a t with a dot in its foot, an l and a dotted c, a
# u on an o, an X hung from a bar, an o slashed, a barred h, an E behind a
# bracket, a closed A, a cup on a crossed stem, a barred round E, and an n
# with a bar run through it. Cap height 1.4, about a unit wide.

LITURGY = {
	# Ra: a P, its bar run out to the right past the bowl.
	"r": [
		poly((0.14, 1.3), (0.28, 1.42), (0.28, 0.12), (0.14, 0.0)),
		poly((0.28, 1.42), (0.76, 1.42), (0.84, 1.32), (0.84, 0.84), (0.28, 0.7)),
		poly((0.04, 0.64), (1.12, 0.64), (1.24, 0.74)),
	],
	# Set: a t whose stem turns up into a cup, a dot in it.
	"s": [
		[(0.2, 1.3), "|", (0.36, 1.44), "|", (0.36, 0.34), (0.44, 0.08), (0.68, 0.0), (0.9, 0.1), (0.98, 0.42)],
		poly((0.0, 0.92), (1.04, 0.92), (1.14, 1.0)),
		dot(0.68, 0.36, 0.07),
	],
	# Ret: an l, and beside it a c closed at the top with a dot.
	"e": [
		poly((0.06, 1.28), (0.2, 1.42), (0.2, 0.1), (0.32, 0.0)),
		poly((0.52, 0.94), (0.64, 1.08), (0.88, 1.02), (0.92, 0.74), (0.6, 0.62)),
		poly((0.52, 0.94), (0.52, 0.1), (0.64, 0.0), (0.9, 0.06)),
		dot(0.84, 0.42, 0.08),
	],
	# Mar: a u standing on an o.
	"m": [
		poly((0.1, 1.32), (0.24, 1.44), (0.24, 0.08), (0.36, 0.0)),
		poly((0.7, 1.44), (0.8, 1.32), (0.8, 0.1), (0.66, 0.0)),
		poly((0.24, 1.0), (0.52, 0.84), (0.8, 1.0)),
		poly((0.36, 0.0), (0.66, 0.0)),
		poly((0.24, 0.72), (0.8, 0.72)),
	],
	# Het: an X hung from a bar.
	"h": [
		poly((0.0, 1.3), (0.86, 1.3), (1.02, 1.46)),
		poly((0.2, 1.3), (0.86, 0.12), (1.02, 0.0)),
		poly((0.8, 1.3), (0.18, 0.1), (0.0, 0.04)),
	],
	# Na: an o slashed from its top left to past its foot.
	"n": [
		[(0.2, 1.18), (0.46, 1.38), (0.8, 1.3), (0.96, 1.0), (0.9, 0.42), (0.68, 0.1), (0.38, 0.06), (0.16, 0.28), (0.14, 0.74), (0.2, 1.18)],
		poly((0.08, 1.38), (1.02, 0.1), (1.14, 0.0)),
	],
	# Sul: an h under a bar.
	"u": [
		poly((0.0, 1.36), (1.0, 1.36), (1.12, 1.48)),
		poly((0.2, 1.36), (0.2, 0.1), (0.06, 0.0)),
		[(0.2, 0.84), (0.48, 0.98), (0.78, 0.9), (0.88, 0.56), (0.86, 0.12), "|", (0.98, 0.0)],
	],
	# Oul: an E behind a bracket.
	"o": [
		[(0.34, 1.32), (0.14, 1.1), (0.08, 0.7), (0.14, 0.28), (0.34, 0.06)],
		poly((0.38, 1.44), (0.38, 0.0)),
		poly((0.38, 1.38), (0.9, 1.38), (0.98, 1.24)),
		poly((0.38, 0.74), (0.84, 0.74)),
		poly((0.38, 0.04), (0.88, 0.04), (0.98, 0.18)),
	],
	# Vet: an A closed at the top, its left leg turned out.
	"v": [
		poly((0.06, 1.28), (0.22, 1.42), (0.8, 1.42)),
		[(0.22, 1.42), "|", (0.22, 0.42), (0.16, 0.14), (0.0, 0.0)],
		poly((0.8, 1.42), (0.8, 0.1), (0.94, 0.0)),
		poly((0.22, 0.66), (0.8, 0.66)),
	],
	# Hex: a cup with a dot in it, on a crossed stem with feet.
	"x": [
		[(0.02, 1.32), (0.2, 1.0), (0.4, 0.62), (0.52, 0.46)],
		[(1.0, 1.32), (0.92, 0.96), (0.7, 0.62), (0.52, 0.46)],
		dot(0.52, 1.0, 0.08),
		poly((0.0, 0.3), (1.02, 0.3), (1.1, 0.38)),
		poly((0.52, 0.46), (0.52, 0.18), (0.3, 0.0)),
		poly((0.52, 0.18), (0.74, 0.0)),
	],
	# Sang: a round E, its bar run out, a stem under it.
	"g": [
		[(0.94, 1.14), (0.72, 1.38), (0.4, 1.38), (0.14, 1.12), (0.06, 0.7), (0.14, 0.3), (0.42, 0.04), (0.74, 0.06), (0.94, 0.28)],
		poly((0.06, 0.72), (1.02, 0.72), (1.12, 0.82)),
		poly((0.52, 0.72), (0.52, 0.0)),
	],
	# Vul: an n with a bar run through it to a point.
	"l": [
		poly((0.06, 1.3), (0.2, 1.42), (0.2, 0.1), (0.06, 0.0)),
		[(0.2, 1.2), (0.5, 1.42), (0.8, 1.32), (0.88, 1.0), "|", (0.86, 0.1), (0.98, 0.0)],
		poly((0.2, 0.62), (1.14, 0.62), (1.26, 0.72)),
	],
}

# ---- the runes ----
#
# Long stems split at their ends as a brush leaves them, bars and bowls.
# The runes go under the letters a to y in their own order, so text in
# English letters writes them as a cipher would. Height 1.42.


def stem(x, top=1.42, bottom=0.0, head=True, foot=True):
	"""A stem with a nib's head flicked to the left and a foot."""
	pts = [(x - 0.1, top - 0.08), (x, top)] if head else [(x, top)]
	pts += [(x, bottom + 0.08), (x - 0.12, bottom)] if foot else [(x, bottom)]
	return poly(*pts)


def feet(x, y=0.0):
	"""A foot split both ways."""
	return poly((x - 0.16, y), (x, y + 0.1), (x + 0.16, y))


HORNS = [(0.0, 1.42), (0.12, 1.08), (0.46, 0.9), (0.8, 1.08), (0.92, 1.42)]

RUNES = [
	("a", [stem(0.46, foot=False), feet(0.46), poly((0.06, 1.24), (0.46, 1.24)), [(0.46, 0.98), (0.7, 1.2), (0.86, 1.42)]]),
	("b", [stem(0.46, foot=False), poly((0.3, 1.36), (0.62, 1.36)), poly((0.46, 0.48), (0.12, 0.04)), poly((0.46, 0.48), (0.82, 0.04))]),
	("c", [[(0.06, 0.02), (0.3, 0.5), (0.5, 1.0), (0.6, 1.3), (0.48, 1.42), (0.34, 1.3)], [(0.38, 0.92), (0.72, 1.0), (0.86, 0.78), (0.62, 0.58), (0.9, 0.36), (0.74, 0.06), (0.4, 0.1)]]),
	("d", [poly((0.12, 1.22), (0.86, 0.04)), poly((0.86, 1.3), (0.1, 0.04)), [(0.12, 1.22), (0.22, 1.42), (0.4, 1.38)]]),
	("e", [poly((0.1, 1.3), (0.86, 0.04)), poly((0.74, 0.98), (0.1, 0.04)), [(0.44, 0.78), (0.6, 1.36), (0.88, 1.3), (0.92, 1.06), (0.72, 0.96)]]),
	("f", [poly((0.0, 1.22), (0.1, 1.4), (0.9, 0.04)), poly((0.84, 0.76), (0.12, 0.04))]),
	("g", [stem(0.46, foot=False), feet(0.46), [(0.46, 1.2), (0.78, 1.16), (0.88, 0.96), (0.76, 0.76), (0.46, 0.7)], poly((0.46, 0.96), (0.08, 0.96), (0.0, 0.86))]),
	("h", [stem(0.46, foot=False), feet(0.46), [(0.46, 1.0), (0.78, 0.96), (0.88, 0.76), (0.76, 0.56), (0.46, 0.5)], poly((0.46, 0.76), (0.08, 0.76), (0.02, 0.66))]),
	("i", [stem(0.46, foot=False), feet(0.46), poly((0.12, 1.1), (0.8, 1.1)), poly((0.46, 0.56), (0.76, 0.62), (0.82, 0.46))]),
	("j", [stem(0.46, foot=False), feet(0.46), poly((0.1, 1.06), (0.82, 1.06)), poly((0.16, 0.5), (0.76, 0.5))]),
	("k", [[(0.86, 1.2), (0.6, 1.38), (0.3, 1.28), (0.12, 0.9), (0.15, 0.4), (0.4, 0.06), (0.76, 0.1)], poly((0.4, 0.86), (0.7, 1.06), (0.62, 0.6)), poly((0.86, 1.2), (0.92, 1.42))]),
	("l", [[(0.26, 1.3), (0.15, 0.8), (0.2, 0.3), (0.44, 0.04), (0.82, 0.12)], poly((0.26, 1.3), (0.52, 1.42), (0.84, 1.36), (0.86, 1.14))]),
	("m", [HORNS, poly((0.46, 0.9), (0.46, 0.0)), poly((0.16, 0.56), (0.76, 0.56)), poly((0.46, 0.4), (0.12, 0.0)), poly((0.46, 0.4), (0.8, 0.0))]),
	("n", [HORNS, poly((0.46, 0.9), (0.1, 0.0)), poly((0.46, 0.9), (0.82, 0.0))]),
	("o", [HORNS, poly((0.46, 0.9), (0.86, 0.0)), poly((0.38, 0.5), (0.04, 0.0)), poly((0.6, 0.04), (0.98, 0.04))]),
	("p", [[(0.4, 1.42), (0.56, 1.36), (0.6, 1.18), (0.44, 0.84), (0.22, 0.42), (0.1, 0.08)], poly((0.1, 0.08), (0.76, 0.08), (0.86, 0.26))]),
	("q", [[(0.46, 1.4), (0.8, 1.16), (0.9, 0.7), (0.8, 0.26), (0.46, 0.02), (0.12, 0.26), (0.02, 0.7), (0.12, 1.16), (0.46, 1.4)]]),
	("r", [[(0.46, 1.4), (0.8, 1.16), (0.9, 0.7), (0.8, 0.26), (0.46, 0.02), (0.12, 0.26), (0.02, 0.7), (0.12, 1.16), (0.46, 1.4)], poly((0.02, 0.7), (1.06, 0.7), (1.14, 0.8))]),
	("s", [stem(0.26, foot=False), poly((0.26, 0.72), (0.7, 0.72)), poly((0.26, 0.06), (0.8, 0.06), (0.9, 0.22))]),
	("t", [stem(0.3, head=False, foot=False), [(0.3, 1.1), (0.1, 1.2), (0.02, 1.42)], poly((0.3, 0.72), (0.72, 0.72)), poly((0.3, 0.06), (0.82, 0.06), (0.92, 0.22))]),
	("u", [stem(0.36), poly((0.36, 1.22), (0.86, 1.22), (0.92, 1.06)), poly((0.36, 0.76), (0.76, 0.76)), [(0.36, 1.22), (0.16, 1.34), (0.0, 1.18), (0.06, 0.96)]]),
	("v", [stem(0.46, foot=False), feet(0.46), poly((0.46, 1.0), (0.08, 1.3)), poly((0.46, 0.6), (0.08, 0.3)), poly((0.46, 1.0), (0.84, 1.3)), poly((0.46, 0.6), (0.84, 0.3))]),
	("w", [stem(0.26, foot=False), feet(0.26), poly((0.26, 1.0), (0.76, 1.36)), poly((0.26, 0.64), (0.76, 1.0))]),
	("x", [[(0.92, 1.3), (0.78, 1.42), (0.58, 1.22), (0.46, 0.7), (0.32, 0.2), (0.14, 0.0), (0.0, 0.12)], poly((0.1, 0.72), (0.86, 0.72))]),
	("y", [[(0.92, 1.3), (0.78, 1.42), (0.58, 1.22), (0.46, 0.7), (0.32, 0.2), (0.14, 0.0), (0.0, 0.12)], poly((0.46, 0.7), (0.78, 0.86))]),
]

RUNE_NAMES = ["Tree", "Grain", "Bow", "Arrow", "Body", "Strength", "Ax", "Fire", "Home", "Door", "Ox", "Mountain",
	"Magic", "Moon", "Boat", "Water", "Shield", "Sun", "Elder", "Child", "Blood", "Quiet", "Gift", "Snow", "Death"]

# ---- the materials ----
#
# Thirteen marks as a brush writes them with its nib held nearly flat,
# its down strokes thick and its across strokes thin: stems in twos and
# threes, boxes on a swept base, bars stacked and slanted. Height 1.5.

SWASH = [(0.12, 0.24), (0.5, 0.2), (0.86, 0.14), (1.0, 0.3)]


def box(x0, y0, x1, y1):
	return [poly((x0, y1), (x1, y1), (x1, y0)), poly((x0, y1), (x0, y0))]


MATERIALS = [
	("a", [[(0.04, 1.5), (0.14, 1.2), (0.4, 1.04), (0.66, 1.2), (0.76, 1.5)], poly((0.26, 1.04), (0.54, 1.04)), poly((0.4, 1.18), (0.4, 0.9)),
		poly((0.14, 0.84), (0.16, 0.1)), poly((0.34, 0.8), (0.36, 0.0)), poly((0.4, 0.6), (0.72, 0.86)), poly((0.44, 0.5), (0.76, 0.04))]),
	("b", [poly((0.06, 1.42), (0.14, 0.62)), poly((0.26, 1.46), (0.34, 0.7)), poly((0.46, 1.5), (0.54, 0.74)), poly((0.0, 0.8), (0.62, 1.02)),
		poly((0.66, 1.12), (0.76, 1.1), (0.64, 0.62), (0.78, 0.4), (0.56, 0.0))]),
	("c", [poly((0.14, 1.0), (0.12, 0.42), (0.26, 0.3)), poly((0.14, 1.0), (0.46, 1.36), (0.66, 1.3)), poly((0.62, 1.46), (0.66, 0.0)), poly((0.32, 0.9), (0.4, 0.4))]),
	("d", [poly((0.04, 0.98), (0.2, 1.1), (0.2, 0.26)), *box(0.36, 0.3, 0.72, 0.94), poly((0.4, 1.3), (0.76, 1.4)), poly((0.44, 1.14), (0.76, 1.22)),
		SWASH, poly((0.0, 0.08), (0.08, 0.2))]),
	("e", [poly((0.2, 1.5), (0.2, 0.3)), poly((0.36, 1.3), (0.36, 1.0)), *box(0.34, 0.3, 0.72, 0.9), poly((0.52, 0.66), (0.52, 0.5)), SWASH, poly((0.0, 0.08), (0.08, 0.2))]),
	("f", [poly((0.26, 1.46), (0.3, 0.96)), poly((0.46, 1.5), (0.5, 1.0)), poly((0.62, 1.36), (0.4, 0.96)), *box(0.2, 0.3, 0.72, 0.8), SWASH]),
	("g", [poly((0.3, 1.46), (0.76, 1.52)), poly((0.26, 1.3), (0.72, 1.36)), poly((0.26, 1.14), (0.66, 1.2)), poly((0.26, 1.3), (0.26, 0.28)),
		poly((0.42, 0.86), (0.72, 0.86), (0.72, 0.3)), SWASH, poly((0.04, 0.08), (0.12, 0.2))]),
	("h", [[(0.0, 1.3), (0.5, 1.32), (0.9, 1.4), (1.0, 1.52)], poly((0.16, 1.1), (0.62, 1.1)), poly((0.2, 1.1), (0.2, 0.76)), poly((0.6, 1.1), (0.6, 0.76)),
		poly((0.1, 0.72), (0.72, 0.72)), poly((0.3, 0.6), (0.3, 0.1)), poly((0.46, 0.6), (0.5, 0.14))]),
	("i", [poly((0.1, 1.4), (0.12, 0.1)), poly((0.3, 1.46), (0.3, 0.2)), poly((0.36, 0.8), (0.62, 1.22)), poly((0.4, 0.74), (0.76, 0.04))]),
	("j", [poly((0.0, 1.34), (0.72, 1.46)), poly((0.14, 1.36), (0.2, 0.7)), poly((0.56, 1.42), (0.5, 0.8)), poly((0.4, 1.2), (0.36, 0.0), (0.2, -0.06)), poly((0.6, 0.8), (0.72, 0.5))]),
	("k", [poly((0.46, 1.5), (0.46, 0.1), (0.3, 0.0)), poly((0.1, 1.0), (0.3, 0.8)), poly((0.14, 0.6), (0.3, 0.5)), poly((0.76, 1.3), (0.56, 0.8)),
		poly((0.56, 0.8), (0.82, 0.4)), poly((0.6, 0.56), (0.86, 0.6))]),
	("l", [poly((0.2, 1.46), (0.26, 0.1)), poly((0.26, 1.4), (0.66, 1.3)), poly((0.34, 1.2), (0.6, 0.9)), poly((0.44, 1.0), (0.72, 0.2))]),
	("m", [poly((0.14, 1.5), (0.2, 0.5)), poly((0.3, 1.3), (0.56, 1.1)), poly((0.3, 1.0), (0.6, 0.86)), poly((0.34, 0.76), (0.66, 0.56)),
		poly((0.56, 0.6), (0.46, -0.06)), poly((0.72, 0.6), (0.66, 0.0))]),
]

MATERIAL_NAMES = ["Ivory", "Wood", "Malachite", "Gold", "Silver", "Lapis", "Red Coral", "Obsidian", "Amber", "Copper", "Brass", "Crystal", "Fallen Iron"]

# ---- the eldritch display hand ----
#
# Tall glyphs of a fine pen, made of a few things stacked: stems run the
# height, rings end them, boxes stack like beads, bowls and hooks hang off
# them, and a long slant crosses some. Written in columns as often as in
# lines. Height 1.4, about half a unit wide.

R = 0.07


def V(x, y0, y1):
	return poly((x, y0), (x, y1))


def H(y, x0, x1):
	return poly((x0, y), (x1, y))


def BOX(x0, y0, x1, y1, r=0.08):
	"""A box with rounded corners, closed."""
	return [(x0 + r, y1), (x1 - r, y1), (x1, y1 - r), (x1, y0 + r), (x1 - r, y0), (x0 + r, y0), (x0, y0 + r), (x0, y1 - r), (x0 + r, y1)]


def CUP(x0, x1, top, bottom):
	"""Open at the top."""
	return [(x0, top), (x0, bottom + 0.1), (x0 + 0.05, bottom + 0.02), ((x0 + x1) / 2, bottom), (x1 - 0.05, bottom + 0.02), (x1, bottom + 0.1), (x1, top)]


def ARCH(x0, x1, bottom, top):
	"""Open at the foot."""
	return [(x0, bottom), (x0, top - 0.1), (x0 + 0.05, top - 0.02), ((x0 + x1) / 2, top), (x1 - 0.05, top - 0.02), (x1, top - 0.1), (x1, bottom)]


def BOWL(x, y0, y1, right=True, deep=0.26):
	"""A bowl off a stem at x, from y0 to y1."""
	s = 1 if right else -1
	m = (y0 + y1) / 2
	return [(x, y1), (x + s * deep * 0.7, y1), (x + s * deep, m + (y1 - m) * 0.4), (x + s * deep, m - (m - y0) * 0.4), (x + s * deep * 0.7, y0), (x, y0)]


def HOOK(x, top, bottom, right=False):
	"""A stem from top down into a hook."""
	s = 1 if right else -1
	return [(x, top), (x, bottom + 0.14), (x + s * 0.04, bottom + 0.03), (x + s * 0.14, bottom), (x + s * 0.22, bottom + 0.06), (x + s * 0.24, bottom + 0.16)]


def CURL(x, y, right=True, up=False):
	"""A stem's end turned into a ring: down (or up) from (x, y)."""
	s = 1 if right else -1
	d = 1 if up else -1
	return [(x, y), (x, y + d * 0.12), (x + s * 0.05, y + d * 0.2), (x + s * 0.12, y + d * 0.2), (x + s * 0.15, y + d * 0.13), (x + s * 0.1, y + d * 0.07), (x + s * 0.02, y + d * 0.1)]


DISPLAY = {
	"a": [V(0.08, 0.0, 1.4), BOWL(0.08, 0.86, 1.4), ring(0.3, 0.22, R), H(0.86, 0.08, 0.34)],
	"b": [BOX(0.04, 0.78, 0.44, 1.4), BOX(0.04, 0.2, 0.44, 0.78), CUP(0.1, 0.38, 0.2, 0.0)],
	"c": [HOOK(0.36, 1.4, 0.0), H(1.2, 0.04, 0.36), H(1.0, 0.12, 0.36), ring(0.12, 0.6, R)],
	"d": [V(0.06, 0.0, 1.4), poly((0.06, 0.2), (0.5, 1.3)), ring(0.4, 0.2, R), BOWL(0.06, 0.5, 0.9, deep=0.2)],
	"e": [ring(0.24, 1.32, R), V(0.24, 0.0, 1.24), BOX(0.04, 0.5, 0.44, 0.9), CURL(0.04, 0.4)],
	"f": [V(0.08, 0.0, 1.4), H(1.14, 0.08, 0.46), H(0.98, 0.08, 0.46), V(0.3, 0.98, 1.3), CURL(0.3, 0.3, up=False), ring(0.4, 0.12, R)],
	"g": [ARCH(0.04, 0.44, 0.7, 1.4), CUP(0.04, 0.44, 0.7, 0.0), H(0.7, 0.0, 0.48)],
	"h": [V(0.06, 0.0, 1.4), V(0.4, 0.0, 1.4), H(0.7, 0.06, 0.4), ring(0.23, 1.1, R), ring(0.23, 0.3, R)],
	"i": [ring(0.22, 1.32, R), V(0.22, 0.0, 1.24), H(0.0, 0.04, 0.4), H(0.62, 0.1, 0.34)],
	"j": [HOOK(0.3, 1.4, 0.0), BOX(0.3, 0.9, 0.5, 1.2), ring(0.12, 0.6, R)],
	"k": [V(0.06, 0.0, 1.4), poly((0.44, 1.3), (0.06, 0.7), (0.44, 0.1)), ring(0.44, 1.37, R)],
	"l": [CURL(0.1, 1.4, right=True, up=False), V(0.1, 1.2, 0.0), H(0.0, 0.1, 0.46), V(0.46, 0.0, 0.2)],
	"m": [ARCH(0.02, 0.24, 0.0, 1.4), ARCH(0.24, 0.46, 0.0, 1.4), ring(0.13, 0.6, R)],
	"n": [V(0.06, 0.0, 1.4), poly((0.06, 1.4), (0.42, 0.0)), V(0.42, 0.0, 1.4), ring(0.42, 1.47, R)],
	"o": [BOX(0.04, 0.0, 0.44, 1.4, 0.16), ring(0.24, 0.7, R)],
	"p": [V(0.08, 0.0, 1.4), BOWL(0.08, 0.9, 1.4), BOWL(0.08, 0.4, 0.9), CURL(0.08, 0.0, right=False, up=True)],
	"q": [BOX(0.04, 0.5, 0.44, 1.4), V(0.24, 0.0, 0.5), poly((0.24, 0.24), (0.48, 0.0)), H(0.94, 0.04, 0.44)],
	"r": [V(0.08, 0.0, 1.4), BOWL(0.08, 0.8, 1.4), poly((0.2, 0.8), (0.46, 0.0)), ring(0.46, 0.12, R)],
	"s": [[(0.44, 1.3), (0.3, 1.4), (0.08, 1.3), (0.06, 1.0), (0.24, 0.72), (0.42, 0.44), (0.4, 0.1), (0.2, 0.0), (0.04, 0.1)], ring(0.44, 1.2, R)],
	"t": [V(0.24, 0.0, 1.4), H(1.4, 0.0, 0.48), H(1.2, 0.06, 0.42), CURL(0.24, 0.0, right=True, up=True)],
	"u": [CUP(0.04, 0.44, 1.4, 0.0), V(0.24, 0.3, 1.1), ring(0.24, 1.17, R)],
	"v": [poly((0.0, 1.4), (0.24, 0.0), (0.48, 1.4)), H(0.9, 0.08, 0.4), ring(0.24, 1.24, R)],
	"w": [V(0.04, 0.0, 1.4), V(0.24, 0.0, 0.9), V(0.44, 0.0, 1.4), H(0.0, 0.04, 0.44), ring(0.24, 0.98, R)],
	"x": [poly((0.0, 1.4), (0.48, 0.0)), poly((0.48, 1.4), (0.0, 0.0)), ring(0.24, 1.2, R), ring(0.24, 0.2, R)],
	"y": [CUP(0.04, 0.44, 1.4, 0.7), HOOK(0.44, 0.7, 0.0), ring(0.24, 1.1, R)],
	"z": [H(1.4, 0.04, 0.44), poly((0.44, 1.4), (0.04, 0.0)), H(0.0, 0.04, 0.44), H(0.7, 0.14, 0.34), CURL(0.44, 0.0, right=True, up=True)],
}

# ---- the eldritch cursive ----
#
# A cursive cipher hand, upright and narrow, of a round pen: loops on its
# ascenders and descenders, and every letter entered and left at its foot,
# so a word is one stroke when the glyphset joins up. Units of the x-height,
# ascenders to 1.9, descenders to -0.85; each letter's first stroke runs
# from its entry, at its left on the baseline, to its exit at its right.

ASCENDER = [(0.0, 0.05), (0.2, 0.6), (0.42, 1.5), (0.45, 1.85), (0.32, 1.9), (0.22, 1.6), (0.2, 0.8)]
O_BOWL = [(0.62, 0.92), "|", (0.35, 1.0), (0.12, 0.8), (0.08, 0.35), (0.25, 0.02), (0.5, 0.2)]
TAIL = [(0.45, -0.6), (0.28, -0.85), (0.12, -0.7), (0.3, -0.3), (0.65, 0.0), (0.9, 0.15)]

CURSIVE = {
	"a": [[(0.0, 0.05), (0.25, 0.4), *O_BOWL, (0.64, 0.92), "|", (0.62, 0.4), (0.66, 0.05), (0.85, 0.02), (1.0, 0.2)]],
	"b": [[*ASCENDER, (0.2, 0.1), (0.35, 0.0), (0.6, 0.25), (0.62, 0.7), (0.45, 0.85), (0.3, 0.7), "|", (0.55, 0.78), (0.85, 0.85)]],
	"c": [[(0.0, 0.05), (0.3, 0.55), (0.62, 0.9), (0.55, 1.0), (0.25, 0.85), (0.1, 0.45), (0.22, 0.05), (0.5, 0.0), (0.85, 0.2)]],
	"d": [[(0.0, 0.05), (0.25, 0.4), *O_BOWL, (0.62, 0.9), (0.75, 1.85), "|", (0.68, 1.2), (0.64, 0.3), (0.7, 0.02), (1.0, 0.2)]],
	"e": [[(0.0, 0.05), (0.3, 0.3), (0.62, 0.62), (0.6, 0.95), (0.4, 1.0), (0.2, 0.7), (0.15, 0.3), (0.32, 0.02), (0.6, 0.05), (0.85, 0.2)]],
	"f": [[(0.0, 0.05), (0.2, 0.5), (0.4, 1.4), (0.5, 1.85), (0.4, 1.9), (0.3, 1.6), (0.25, 0.5), (0.22, -0.5), (0.15, -0.85), (0.05, -0.8), (0.1, -0.4), (0.4, 0.0), (0.7, 0.2)],
		[(0.05, 0.95), (0.5, 1.0)]],
	"g": [[(0.0, 0.05), (0.25, 0.4), *O_BOWL, (0.64, 0.92), "|", (0.6, 0.2), *TAIL]],
	"h": [[*ASCENDER, (0.18, 0.0), "|", (0.25, 0.55), (0.45, 0.95), (0.62, 0.85), (0.62, 0.3), (0.68, 0.02), (0.95, 0.2)]],
	"i": [[(0.0, 0.05), (0.25, 0.55), (0.35, 0.95), "|", (0.3, 0.4), (0.35, 0.05), (0.55, 0.02), (0.75, 0.2)], dot(0.38, 1.32, 0.06)],
	"j": [[(0.0, 0.05), (0.25, 0.55), (0.38, 0.95), "|", (0.35, 0.2), (0.3, -0.6), (0.12, -0.85), (0.02, -0.7), (0.15, -0.35), (0.45, 0.0), (0.7, 0.15)], dot(0.4, 1.32, 0.06)],
	"k": [[*ASCENDER, (0.18, 0.0), "|", (0.24, 0.45), (0.55, 0.95), (0.65, 0.75), (0.35, 0.5), "|", (0.6, 0.05), (0.9, 0.2)]],
	"l": [[*ASCENDER, (0.22, 0.1), (0.4, 0.0), (0.7, 0.2)]],
	"m": [[(0.0, 0.05), (0.12, 0.55), (0.18, 0.95), "|", (0.15, 0.0), "|", (0.22, 0.6), (0.38, 0.95), (0.5, 0.85), (0.5, 0.0), "|", (0.55, 0.6), (0.72, 0.95), (0.85, 0.85), (0.85, 0.2), (0.95, 0.02), (1.15, 0.2)]],
	"n": [[(0.0, 0.05), (0.12, 0.55), (0.18, 0.95), "|", (0.15, 0.0), "|", (0.22, 0.6), (0.42, 0.95), (0.58, 0.85), (0.58, 0.2), (0.68, 0.02), (0.9, 0.2)]],
	"o": [[(0.0, 0.05), (0.3, 0.5), (0.55, 0.95), (0.3, 0.98), (0.12, 0.7), (0.15, 0.25), (0.35, 0.02), (0.6, 0.25), (0.58, 0.85), "|", (0.6, 0.8), (0.9, 0.85)]],
	"p": [[(0.0, 0.05), (0.15, 0.55), (0.25, 0.95), "|", (0.2, -0.85), "|", (0.22, 0.5), (0.45, 0.95), (0.62, 0.8), (0.6, 0.25), (0.4, 0.0), (0.25, 0.15), "|", (0.5, 0.05), (0.8, 0.2)]],
	"q": [[(0.0, 0.05), (0.25, 0.4), *O_BOWL, (0.62, 0.92), "|", (0.6, -0.85), "|", (0.62, -0.2), (0.9, 0.15)]],
	"r": [[(0.0, 0.05), (0.2, 0.6), (0.3, 0.98), "|", (0.5, 0.9), (0.5, 0.4), (0.55, 0.02), (0.8, 0.2)]],
	"s": [[(0.0, 0.05), (0.3, 0.6), (0.42, 1.0), "|", (0.55, 0.5), (0.5, 0.1), (0.3, 0.0), (0.15, 0.15), "|", (0.4, 0.05), (0.75, 0.2)]],
	"t": [[(0.0, 0.05), (0.2, 0.6), (0.35, 1.5), "|", (0.25, 0.4), (0.3, 0.05), (0.5, 0.02), (0.75, 0.2)], [(0.05, 1.0), (0.55, 1.05)]],
	"u": [[(0.0, 0.05), (0.12, 0.55), (0.18, 0.95), "|", (0.15, 0.3), (0.25, 0.02), (0.45, 0.1), (0.58, 0.95), "|", (0.56, 0.3), (0.62, 0.02), (0.88, 0.2)]],
	"v": [[(0.0, 0.05), (0.12, 0.55), (0.18, 0.95), "|", (0.2, 0.4), (0.35, 0.02), (0.55, 0.4), (0.6, 0.9), "|", (0.62, 0.8), (0.9, 0.85)]],
	"w": [[(0.0, 0.05), (0.1, 0.55), (0.15, 0.95), "|", (0.15, 0.3), (0.25, 0.02), (0.42, 0.3), (0.45, 0.8), "|", (0.48, 0.3), (0.6, 0.02), (0.75, 0.4), (0.78, 0.9), "|", (0.8, 0.8), (1.1, 0.85)]],
	"x": [[(0.0, 0.05), (0.2, 0.55), (0.3, 0.95), "|", (0.45, 0.5), (0.6, 0.05), (0.85, 0.2)], [(0.6, 0.95), (0.25, 0.05)]],
	"y": [[(0.0, 0.05), (0.12, 0.55), (0.18, 0.95), "|", (0.15, 0.3), (0.25, 0.02), (0.45, 0.1), (0.58, 0.95), "|", (0.55, 0.2), *TAIL]],
	"z": [[(0.0, 0.05), (0.2, 0.6), (0.3, 0.95), "|", (0.6, 0.95), "|", (0.15, 0.05), "|", (0.45, 0.15), (0.55, -0.4), (0.4, -0.8), (0.2, -0.7), (0.4, -0.3), (0.7, 0.0), (0.9, 0.15)]],
}


def placer(strokes, baseline, unit, tall=1.0):
	"""Script units to glyph units: centred across (on its strokes' extent),
	its baseline at `baseline` in the glyph box, `unit` glyph units to one
	of the script's across and `tall` times that up."""
	xs = [p[0] for s in strokes for p in s if p != "|"]
	cx = (min(xs) + max(xs)) / 2
	return lambda p: ((p[0] - cx) * unit, baseline - p[1] * unit * tall)


def build(out_dir):
	sets = {
		# Cap height 1.4 units from the baseline at 0.7: as tall as plain's
		# capitals and ascenders. The display hand stands taller, to 1.75.
		"lang_liturgy": (LITURGY, 0.7, 1.0, 1.0, {"character_padding": 0.22, "space_width": 0.6}),
		"missal_runes": (dict(RUNES), 0.7, 1.0, 1.0, {"character_padding": 0.24, "space_width": 0.6}),
		"missal_materials": (dict(MATERIALS), 0.72, 0.96, 1.0, {"character_padding": 0.22, "space_width": 0.6}),
		"eldritch_display": (DISPLAY, 0.8, 1.0, 1.25, {"character_padding": 0.16, "space_width": 0.4}),
	}
	for name, (glyphs, baseline, unit, tall, settings) in sets.items():
		out = os.path.join(out_dir, name + ".json")
		write_glyphset(out, {**settings, "glyphs": {k: path(v, placer(v, baseline, unit, tall)) for k, v in glyphs.items()}})
		print("wrote", out)
	# The cursive: x-height 0.62 glyph units over plain's baseline, so its
	# ascenders reach about as high as plain's capitals; entered and left at
	# its foot, joined up.
	unit, baseline = 0.62, 0.7
	letters = "abcdefghijklmnopqrstuvwxyz"
	joins = {"enter": letters, "leave": letters, "leave_high": "bovw", "x_height": round(baseline - unit, 4), "baseline": baseline}
	out = os.path.join(out_dir, "eldritch_cursive.json")
	write_glyphset(out, {"character_padding": 0.0, "space_width": 0.5, "fallback": "plain", "joins": joins,
		"glyphs": {k: path(v, placer(v, baseline, unit)) for k, v in CURSIVE.items()}})
	print("wrote", out)


if __name__ == "__main__":
	here = os.path.dirname(os.path.abspath(__file__))
	build(sys.argv[1] if len(sys.argv) > 1 else os.path.join(here, "..", "webapp", "library", "glyphsets"))
