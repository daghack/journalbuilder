#!/usr/bin/env python3
"""Builds the library's broad-nib faces, webapp/library/glyphsets/:
blackletter.json, the textura of the books of hours, all straight strokes
and diamond feet; rotunda.json, round blackletter, its bowls drawn round;
missal_hand.json, a book hand of round letters on straight stems;
missal_italic.json, its italic; jagged_caps.json, spurred display
capitals; and lombardic.json, versals, their thick strokes laid flat.
Their style files (styles/NAME.json) give each its nib.

Run with a directory to write them there instead.

They're drawn for the Fraktur brush's flat nib, its thin stroke running
along its edge (up to the right, at the angle the style turns it to) and
its thick one across: the strokes here are the nib's centre's path, so
the weight comes from the brush, not the glyph.

Each glyph is its strokes, in the order a pen writes them. A stroke is a
list of points the nib passes through; a "|" between points makes a corner
there (`poly` puts one between every pair, as textura's strokes are all
corners). Points are in x-heights: the baseline at 0, the x-height at 1, y
up. Glyphs are placed with plain's metrics, so faces mix: the baseline at
0.7 in glyph units, the x-height 0.98 above it, and each glyph centred."""

import os
import math
from glyph_curves import path, spline, write_glyphset, _sample

# Plain's metrics, in glyph units (y down).
BASELINE = 0.7
X_HEIGHT = 0.98


def poly(*points):
	"""A stroke with a corner at every point."""
	out = []
	for p in points:
		if out:
			out.append("|")
		out.append(p)
	return out


# ---- textura ----
#
# Five nibs to the x-height; ascenders and descenders half an x-height;
# capitals 1.4. A minim starts with a short thick stroke down to the right,
# the diamond of its head, runs straight down, and ends with another, its
# foot. Stems stand 0.4 apart, so counters are about as wide as stems.

XH, ASC, DESC = 1.0, 1.5, -0.5
D = 0.1  # how far a head or a foot moves down and across


def minim(x, top=XH, bottom=0.0, head=True, foot=True):
	points = []
	points += [(x - D, top), (x, top - D)] if head else [(x, top)]
	points += [(x, bottom + D), (x + D, bottom)] if foot else [(x, bottom)]
	return poly(*points)


# Rotunda's bowls are round where textura's are broken: its strokes pass
# smoothly through the points where textura's turn.
ROUND = False


def smooth(*points):
	"""A stroke with corners only at its ends."""
	return list(points) if ROUND else poly(*points)


def arch(x0, x1, top=XH, bottom=0.0, foot=True, start=0.72):
	"""A minim at x1 reached by a hairline up from the stem at x0, as n's
	second is."""
	if ROUND:
		# round over, a corner at the shoulder, then straight down
		over = [(x0, top * start), (x0 + 0.4 * (x1 - x0), top + 0.01), (x1 - 0.04, top - 0.08), (x1, top - 0.25), "|"]
		return over + ([(x1, bottom + D), "|", (x1 + D, bottom)] if foot else [(x1, bottom)])
	points = [(x0, top * start), (x1 - D, top + 0.02), (x1, top - D)]
	points += [(x1, bottom + D), (x1 + D, bottom)] if foot else [(x1, bottom)]
	return poly(*points)


def dot(x, y=XH + 0.32):
	"""A diamond: the nib moved its own width's worth down to the right."""
	return poly((x - D * 0.5, y + D * 0.5), (x + D * 0.5, y - D * 0.5))


# The halves of an o: its left side, thin at the top and thick at the
# foot; and its right, thick at the top and thin at the foot.
def left_side(x0, x1, top=XH, bottom=0.0):
	m = (x0 + x1) / 2
	if ROUND:
		return [(m, top + 0.05), (x0 + 0.04, top - 0.22), (x0, (top + bottom) / 2), (x0 + 0.05, bottom + 0.2), (m, bottom - 0.05)]
	return poly((m, top + 0.05), (x0, top - 0.15), (x0, bottom + 0.15), (m, bottom - 0.05))


def right_side(x0, x1, top=XH, bottom=0.0):
	m = (x0 + x1) / 2
	if ROUND:
		return [(m, top + 0.05), (x1 - 0.05, top - 0.2), (x1, (top + bottom) / 2), (x1 - 0.04, bottom + 0.22), (m, bottom - 0.05)]
	return poly((m, top + 0.05), (x1, top - 0.15), (x1, bottom + 0.15), (m, bottom - 0.05))


def broken_letters():
	"""The lower case: textura's, or rotunda's if ROUND is set."""
	return {
		"a": [
			poly((0.0, XH - 0.2), (0.2, XH + 0.04), (0.4, XH - 0.1), (0.4, D), (0.4 + D, 0.0)),
			poly((0.4, 0.58), (0.02, 0.42), (0.02, 0.14), (0.18, -0.03), (0.4, 0.16)),
		],
		"b": [
			minim(0.0, ASC, foot=False) + ["|", (0.2, -0.05)],
			poly((0.0, XH - 0.25), (0.2, XH + 0.05), (0.4, XH - 0.15), (0.4, 0.15), (0.2, -0.05)),
		],
		"c": [
			left_side(0.0, 0.4),
			poly((0.2, XH + 0.05), (0.38, XH - 0.12)),
		],
		"d": [
			left_side(0.0, 0.4),
			poly((0.2, XH + 0.05), (0.4, XH - 0.1)),
			minim(0.4, ASC),
			poly((0.2, -0.05), (0.4, 0.15)),
		],
		"e": [
			left_side(0.0, 0.4),
			poly((0.2, XH + 0.05), (0.4, XH - 0.12), (0.4, 0.62), (0.02, 0.46)),
			poly((0.2, -0.05), (0.4, 0.12)),
		],
		"f": [
			poly((0.36, ASC - 0.12), (0.2, ASC + 0.02), (0.0, ASC - 0.16), (0.0, D), (D, 0.0)),
			poly((-0.14, XH - 0.02), (0.26, XH - 0.02)),
		],
		"g": [
			left_side(0.0, 0.4),
			poly((0.2, XH + 0.05), (0.4, XH - 0.1), (0.4, -0.25), (0.22, DESC + 0.02), (-0.02, DESC + 0.04)),
			poly((0.2, -0.05), (0.4, 0.15)),
		],
		"h": [
			minim(0.0, ASC),
			poly((0.0, XH * 0.72), (0.3, XH + 0.02), (0.4, XH - D), (0.4, -0.2), (0.26, DESC + 0.12)),
		],
		"i": [minim(0.0), dot(0.0)],
		"j": [
			poly((-D, XH), (0.0, XH - D), (0.0, -0.25), (-0.12, DESC + 0.05), (-0.28, DESC + 0.05)),
			dot(0.0),
		],
		"k": [
			minim(0.0, ASC),
			poly((0.0, 0.42), (0.28, XH + 0.02), (0.36, XH - 0.1), (0.1, 0.52)),
			poly((0.1, 0.52), (0.34, 0.12), (0.34 + D, 0.0)),
		],
		"l": [minim(0.0, ASC)],
		"m": [minim(0.0), arch(0.0, 0.4), arch(0.4, 0.8)],
		"n": [minim(0.0), arch(0.0, 0.4)],
		"o": [left_side(0.0, 0.4), right_side(0.0, 0.4)],
		"p": [
			minim(0.0, XH, DESC, foot=False) + ["|", (-0.12, DESC)],
			poly((0.0, XH - 0.25), (0.2, XH + 0.05), (0.4, XH - 0.15), (0.4, 0.15), (0.2, -0.05), (0.0, 0.1)),
		],
		"q": [
			left_side(0.0, 0.4),
			poly((0.2, XH + 0.05), (0.4, XH - 0.1), (0.4, DESC), "|", (0.52, DESC)),
			poly((0.2, -0.05), (0.4, 0.15)),
		],
		"r": [
			minim(0.0),
			poly((0.0, XH * 0.72), (0.22, XH + 0.03), (0.34, XH - 0.1)),
		],
		"s": [
			poly((0.36, XH - 0.12), (0.2, XH + 0.05), (0.02, XH - 0.13), (0.02, 0.66), (0.36, 0.36), (0.36, 0.13), (0.18, -0.05), (0.0, 0.12)),
		],
		"t": [
			poly((0.0, XH + 0.3), (0.0, D), (D, 0.0), (0.24, 0.1)),
			poly((-0.14, XH - 0.02), (0.24, XH - 0.02)),
		],
		"u": [
			minim(0.0) + ["|", (0.4, 0.26)],
			minim(0.4),
		],
		"v": [
			poly((-D, XH), (0.0, XH - D), (0.0, 0.15), (0.18, -0.02)),
			poly((0.3, XH), (0.4, XH - D), (0.4, 0.3), (0.18, -0.02)),
		],
		"w": [
			poly((-D, XH), (0.0, XH - D), (0.0, 0.15), (0.18, -0.02)),
			poly((0.3, XH), (0.4, XH - D), (0.4, 0.15), (0.58, -0.02)),
			poly((0.7, XH), (0.8, XH - D), (0.8, 0.3), (0.58, -0.02)),
		],
		"x": [
			poly((-0.06, XH), (0.04, XH - 0.08), (0.36, 0.08), (0.46, 0.0)),
			poly((0.4, XH), (-0.02, 0.0)),
		],
		"y": [
			minim(0.0) + ["|", (0.4, 0.26)],
			poly((0.4 - D, XH), (0.4, XH - D), (0.4, -0.25), (0.24, DESC + 0.04), (0.0, DESC + 0.06)),
		],
		"z": [
			poly((-0.02, XH - 0.06), (0.1, XH + 0.02), (0.38, XH - 0.04), (0.0, 0.06), (0.28, -0.02), (0.42, 0.06)),
		],
	}


TEXTURA = broken_letters()


CAP = 1.4

TEXTURA_CAPITALS = {
	"A": [
		poly((-D, 0.06), (0.0, 0.18), (0.0, CAP - 0.35), (0.27, CAP + 0.03), (0.56, CAP - 0.2), (0.56, D), (0.56 + D, 0.0)),
		poly((0.0, 0.64), (0.56, 0.64)),
	],
	"B": [
		minim(0.0, CAP, foot=False) + ["|", (0.12, -0.04)],
		poly((0.0, CAP - 0.06), (0.36, CAP + 0.03), (0.5, CAP - 0.14), (0.5, 0.88), (0.3, 0.74), (0.0, 0.74)),
		poly((0.3, 0.74), (0.58, 0.6), (0.58, 0.15), (0.38, -0.04), (0.12, -0.04)),
	],
	"C": [
		left_side(0.0, 0.6, CAP),
		poly((0.3, CAP + 0.05), (0.58, CAP - 0.16)),
		poly((0.3, -0.05), (0.58, 0.16)),
		poly((0.18, 0.3), (0.18, CAP - 0.3)),
	],
	"D": [
		poly((-D, CAP), (0.0, CAP - D), (0.0, D), (0.14, -0.04), (0.34, -0.04)),
		poly((0.0, CAP - D), (0.34, CAP + 0.04), (0.62, CAP - 0.25), (0.62, 0.22), (0.34, -0.04)),
	],
	"E": [
		left_side(0.0, 0.56, CAP),
		poly((0.28, CAP + 0.05), (0.56, CAP - 0.16)),
		poly((0.0, 0.72), (0.42, 0.72)),
		poly((0.28, -0.05), (0.56, 0.16)),
	],
	"F": [
		minim(0.0, CAP),
		poly((0.0, CAP - 0.06), (0.4, CAP - 0.06), (0.56, CAP - 0.2)),
		poly((0.0, 0.72), (0.4, 0.72)),
	],
	"G": [
		left_side(0.0, 0.6, CAP),
		poly((0.3, CAP + 0.05), (0.58, CAP - 0.16)),
		poly((0.3, -0.05), (0.6, 0.16), (0.6, 0.62), (0.34, 0.62)),
	],
	"H": [
		minim(0.0, CAP),
		minim(0.62, CAP),
		poly((0.0, 0.72), (0.62, 0.72)),
	],
	"I": [
		minim(0.0, CAP),
		poly((-0.14, 0.6), (0.14, 0.84)),
	],
	"J": [
		poly((-D, CAP), (0.0, CAP - D), (0.0, 0.05), (-0.16, -0.24), (-0.36, -0.2)),
		poly((-0.14, 0.6), (0.14, 0.84)),
	],
	"K": [
		minim(0.0, CAP),
		poly((0.0, 0.6), (0.5, CAP - 0.02), (0.6, CAP - 0.12)),
		poly((0.16, 0.72), (0.52, 0.12), (0.52 + D, 0.0)),
	],
	"L": [
		minim(0.0, CAP, foot=False) + ["|", (0.14, -0.04), (0.5, -0.04), (0.6, 0.1)],
	],
	"M": [minim(0.0, CAP), arch(0.0, 0.46, CAP), arch(0.46, 0.92, CAP)],
	"N": [minim(0.0, CAP), arch(0.0, 0.56, CAP)],
	"O": [left_side(0.0, 0.66, CAP), right_side(0.0, 0.66, CAP)],
	"P": [
		minim(0.0, CAP),
		poly((0.0, CAP - D), (0.34, CAP + 0.04), (0.6, CAP - 0.2), (0.6, 0.78), (0.34, 0.6), (0.0, 0.62)),
	],
	"Q": [
		left_side(0.0, 0.66, CAP),
		right_side(0.0, 0.66, CAP),
		poly((0.33, -0.05), (0.56, -0.26), (0.78, -0.22)),
	],
	"R": [
		minim(0.0, CAP),
		poly((0.0, CAP - D), (0.34, CAP + 0.04), (0.6, CAP - 0.2), (0.6, 0.78), (0.34, 0.6), (0.0, 0.62)),
		poly((0.3, 0.6), (0.58, 0.12), (0.58 + D, 0.0)),
	],
	"S": [
		poly((0.5, CAP - 0.16), (0.28, CAP + 0.05), (0.04, CAP - 0.18), (0.04, 0.9), (0.5, 0.52), (0.5, 0.16), (0.26, -0.05), (0.0, 0.16)),
	],
	"T": [
		poly((-0.06, CAP - 0.16), (0.06, CAP - 0.04), (0.66, CAP - 0.04)),
		poly((0.3, CAP - 0.04), (0.3, D), (0.3 + D, 0.0)),
	],
	"U": [
		minim(0.0, CAP) + ["|", (0.6, 0.3)],
		minim(0.6, CAP),
	],
	"V": [
		poly((-D, CAP), (0.0, CAP - D), (0.0, 0.2), (0.28, -0.03)),
		poly((0.5, CAP), (0.6, CAP - D), (0.6, 0.42), (0.28, -0.03)),
	],
	"W": [
		poly((-D, CAP), (0.0, CAP - D), (0.0, 0.2), (0.26, -0.03)),
		poly((0.4, CAP), (0.5, CAP - D), (0.5, 0.2), (0.76, -0.03)),
		poly((0.9, CAP), (1.0, CAP - D), (1.0, 0.42), (0.76, -0.03)),
	],
	"X": [
		poly((-0.06, CAP), (0.04, CAP - D), (0.56, D), (0.66, 0.0)),
		poly((0.6, CAP), (-0.02, 0.0)),
	],
	"Y": [
		poly((-D, CAP), (0.0, CAP - D), (0.0, 0.36), (0.3, 0.14)),
		poly((0.5, CAP), (0.6, CAP - D), (0.6, -0.1), (0.4, DESC + 0.06), (0.1, DESC + 0.08)),
	],
	"Z": [
		poly((-0.02, CAP - 0.06), (0.15, CAP + 0.02), (0.6, CAP - 0.04), (0.0, 0.06), (0.45, -0.02), (0.62, 0.08)),
		poly((0.1, 0.7), (0.5, 0.7)),
	],
}

# Digits as tall as ascenders are, near enough: lining.
DH = 1.22

TEXTURA_FIGURES = {
	"0": [left_side(0.0, 0.44, DH), right_side(0.0, 0.44, DH)],
	"1": [poly((-0.16, DH - 0.24), (0.0, DH + 0.02), (0.0, D), (D, 0.0))],
	"2": [poly((0.0, DH - 0.25), (0.2, DH + 0.02), (0.42, DH - 0.2), (0.42, DH - 0.45), (0.0, 0.06), (0.3, -0.02), (0.46, 0.08))],
	"3": [
		poly((0.0, DH - 0.17), (0.2, DH + 0.02), (0.42, DH - 0.2), (0.42, DH - 0.42), (0.18, 0.62)),
		poly((0.18, 0.62), (0.44, 0.45), (0.44, 0.15), (0.22, -0.04), (0.0, 0.12)),
	],
	"4": [poly((0.36, 0.0), (0.36, DH + 0.02), (-0.04, 0.38), (0.5, 0.38))],
	"5": [poly((0.44, DH), (0.04, DH), (0.0, 0.7), (0.25, 0.75), (0.44, 0.55), (0.44, 0.15), (0.22, -0.04), (0.0, 0.12))],
	"6": [poly((0.4, DH - 0.1), (0.2, DH + 0.02), (0.0, DH - 0.22), (0.0, 0.15), (0.2, -0.04), (0.42, 0.15), (0.42, 0.5), (0.22, 0.68), (0.0, 0.52))],
	"7": [poly((0.0, DH), (0.46, DH), (0.12, 0.0))],
	"8": [poly((0.21, 0.64), (0.02, 0.84), (0.02, DH - 0.18), (0.21, DH + 0.02), (0.4, DH - 0.18), (0.4, 0.84), (0.21, 0.64), (0.0, 0.44), (0.0, 0.15), (0.21, -0.04), (0.44, 0.15), (0.44, 0.44), (0.21, 0.64))],
	"9": [poly((0.0, 0.1), (0.22, -0.02), (0.42, 0.22), (0.42, DH - 0.18), (0.22, DH + 0.02), (0.0, DH - 0.18), (0.0, 0.7), (0.2, 0.52), (0.42, 0.68))],
}

TEXTURA_MARKS = {
	".": [dot(0.0, 0.05)],
	",": [poly((-0.05, 0.12), (0.06, 0.02), (0.0, -0.22))],
	";": [dot(0.0, 0.7), poly((-0.05, 0.12), (0.06, 0.02), (0.0, -0.22))],
	":": [dot(0.0, 0.7), dot(0.0, 0.05)],
	"!": [poly((-0.05, CAP), (0.0, CAP - 0.05), (0.0, 0.38)), dot(0.0, 0.05)],
	"?": [poly((0.0, DH - 0.12), (0.2, DH + 0.05), (0.42, DH - 0.14), (0.42, DH - 0.36), (0.18, 0.6), (0.18, 0.38)), dot(0.18, 0.05)],
	"'": [poly((0.02, CAP + 0.04), (0.0, CAP - 0.24))],
	"\u2019": [poly((-0.03, CAP + 0.02), (0.06, CAP - 0.06), (0.0, CAP - 0.28))],
	"\"": [poly((0.02, CAP + 0.04), (0.0, CAP - 0.24)), poly((0.2, CAP + 0.04), (0.18, CAP - 0.24))],
	"-": [poly((0.0, 0.52), (0.3, 0.52))],
	"(": [poly((0.16, CAP + 0.06), (0.0, CAP - 0.22), (0.0, -0.02), (0.16, -0.3))],
	")": [poly((0.0, CAP + 0.06), (0.16, CAP - 0.22), (0.16, -0.02), (0.0, -0.3))],
}


# ---- the round hands: rotunda, the Missal's book hand and its italic ----
#
# One skeleton, drawn smooth where textura breaks: bowls are curves, a
# minim's foot turns up to the right, and its head is a short entry stroke
# into its top. A hand's numbers make the difference: how far apart its
# stems stand, how high its ascenders reach, how big its heads and feet
# are, and where its arches branch from the stem (an italic's low down,
# a book hand's high up).


class Hand:
	def __init__(self, w, asc, desc, entry, hook, branch, cap, italic=False):
		self.w, self.asc, self.desc = w, asc, desc
		self.entry, self.hook, self.branch, self.cap = entry, hook, branch, cap
		self.italic = italic

	def head(self, x, top):
		"""The pen coming in from the left, up into a stem's top: a corner."""
		e = self.entry
		return [(x - e, top - e * 0.7), (x, top), "|"] if e else [(x, top)]

	def foot(self, x, bottom=0.0):
		"""A stem's foot, turning up to the right."""
		h = self.hook
		if not h:
			return [(x, bottom)]
		return [(x, bottom + 1.6 * h), (x + 0.25 * h, bottom + 0.35 * h), (x + h, bottom - 0.05), (x + 1.7 * h, bottom + 0.45 * h)]

	def stem(self, x, top=1.0, bottom=0.0, head=True, foot=True):
		pts = self.head(x, top) if head else [(x, top)]
		if foot:
			return pts + self.foot(x, bottom)
		return pts + [(x, bottom)]

	def arch(self, x0, x1, foot=True, top=1.0):
		"""From the stem at x0 over to a stem at x1, as n's is."""
		b, w = self.branch, x1 - x0
		pts = [(x0, b), (x0 + 0.18 * w, b + (top - b) * 0.75), (x0 + 0.5 * w, top + 0.01), (x1 - 0.04 * w, top - 0.12), (x1, top - 0.3)]
		return pts + (self.foot(x1) if foot else [(x1, 0.0)])

	def bowl(self, x0, x1, top=1.0, bottom=0.0, open_right=False):
		"""An o's oval, from its top round anticlockwise (down its left)."""
		m = (x0 + x1) / 2
		pts = [(m + 0.02, top + 0.01), (x0 + 0.04 * (x1 - x0), top - 0.25 * (top - bottom)), (x0, (top + bottom) / 2), (x0 + 0.08 * (x1 - x0), bottom + 0.2 * (top - bottom)), (m, bottom - 0.01), (x1 - 0.06 * (x1 - x0), bottom + 0.22 * (top - bottom))]
		if open_right:
			return pts
		return pts + [(x1, (top + bottom) / 2), (x1 - 0.08 * (x1 - x0), top - 0.2 * (top - bottom)), (m + 0.02, top + 0.01)]

	def dot(self, x, y=1.32):
		return poly((x - 0.05, y - 0.04), (x + 0.05, y + 0.05))


def round_letters(h):
	W, A, Dn = h.w, h.asc, h.desc
	f = h.foot
	L = {}
	if h.italic:
		# single-storey a, as d without its ascender
		L["a"] = [h.bowl(0.0, W, open_right=True) + [(W, 0.6)], h.stem(W, 1.0, head=False)]
	else:
		L["a"] = [
			[(0.04, 0.8), (0.2, 1.01), (W - 0.03, 0.9), (W, 0.6)] + f(W),
			[(W, 0.58), (0.14, 0.5), (0.0, 0.25), (0.1, 0.0), (0.3, 0.04), (W, 0.22)],
		]
	L["b"] = [
		h.stem(0.0, A, foot=False),
		[(0.0, h.branch * 0.85), (0.16, 0.94), (W * 0.62, 1.01), (W + 0.02, 0.7), (W, 0.25), (W * 0.62, -0.01), (0.0, 0.08)],
	]
	L["c"] = [[(W - 0.02, 0.84), (W * 0.55, 1.01), (0.04, 0.8), (0.0, 0.45), (0.08, 0.1), (W * 0.5, -0.01), (W + 0.02, 0.16)]]
	if h.italic:
		L["d"] = [h.bowl(0.0, W, open_right=True) + [(W, 0.6)], h.stem(W, A, head=True)]
	else:
		# uncial: its ascender swept back over the bowl
		L["d"] = [
			h.bowl(0.0, W, open_right=True) + [(W, 0.6)],
			[(-0.02, A - 0.12), (0.18, A + 0.01), (W - 0.04, A - 0.3), (W, 0.8)] + f(W),
		]
	L["e"] = [[(0.03, 0.5), (W - 0.02, 0.62), (W - 0.06, 0.92), (W * 0.5, 1.01), (0.04, 0.82), (0.0, 0.45), (0.08, 0.1), (W * 0.5, -0.01), (W + 0.02, 0.17)]]
	if h.italic:
		L["f"] = [
			[(W + 0.08, A - 0.1), (W - 0.04, A + 0.01), (0.12, A - 0.2), (0.06, 0.8), (0.0, -0.1), (-0.08, Dn + 0.1), (-0.24, Dn + 0.02)],
			[(-0.12, 0.98), (W - 0.04, 0.98)],
		]
	else:
		L["f"] = [
			[(W + 0.02, A - 0.1), (W - 0.1, A + 0.01), (0.06, A - 0.18), (0.02, 0.9), (0.02, -0.1), (-0.04, Dn * 0.55)],
			[(-0.12, 0.98), (W - 0.06, 0.98)],
		]
	L["g"] = [
		h.bowl(0.0, W, bottom=0.25, open_right=True) + [(W, 0.6)],
		[(W, 1.0), (W, -0.12), (W - 0.12, Dn + 0.04), (0.1, Dn + 0.01), (-0.04, Dn + 0.14)],
	]
	L["h"] = [h.stem(0.0, A, foot=not h.italic), h.arch(0.0, W)]
	L["i"] = [h.stem(0.0), h.dot(0.02)]
	L["j"] = [h.head(0.0, 1.0) + [(0.0, -0.1), (-0.08, Dn + 0.06), (-0.26, Dn + 0.02)], h.dot(0.02)]
	if h.italic:
		L["k"] = [h.stem(0.0, A, foot=False), [(0.0, 0.4), (0.2, 0.88), (W, 0.94), (W - 0.04, 0.7), (0.1, 0.48), "|", (W * 0.6, 0.44), (W - 0.04, 0.1)] + f(W)[1:]]
	else:
		L["k"] = [h.stem(0.0, A), [(W, 1.0), (0.04, 0.5), "|", (0.14, 0.58), (W * 0.8, 0.18)] + f(W)[1:]]
	L["l"] = [h.stem(0.0, A)]
	m = W * 0.92
	L["m"] = [h.stem(0.0, foot=not h.italic), h.arch(0.0, m, foot=False), h.arch(m, 2 * m)]
	L["n"] = [h.stem(0.0, foot=not h.italic), h.arch(0.0, W)]
	L["o"] = [h.bowl(0.0, W)]
	L["p"] = [
		h.stem(0.0, 1.0, Dn, foot=False) + ["|", (-0.1, Dn), "|", (0.12, Dn)],
		[(0.0, h.branch * 0.9), (0.16, 0.94), (W * 0.62, 1.01), (W + 0.02, 0.7), (W, 0.25), (W * 0.62, -0.01), (0.0, 0.08)],
	]
	L["q"] = [
		h.bowl(0.0, W, open_right=True) + [(W, 0.6)],
		[(W, 1.0), (W, Dn), "|", (W - 0.1, Dn), "|", (W + 0.12, Dn)],
	]
	L["r"] = [h.stem(0.0, foot=not h.italic), [(0.0, h.branch), (0.12, 0.9), (W * 0.62, 1.01), (W * 0.9, 0.9)]]
	L["s"] = [[(W - 0.04, 0.86), (W * 0.5, 1.01), (0.04, 0.84), (0.06, 0.62), (W * 0.5, 0.5), (W, 0.34), (W - 0.02, 0.1), (W * 0.45, -0.01), (-0.02, 0.12)]]
	L["t"] = [[(0.0, 1.3), (0.0, 0.9)] + f(0.0), [(-0.12, 0.96), (W * 0.62, 0.96)]]
	L["u"] = [
		h.head(0.0, 1.0) + [(0.0, 0.3), (0.06, 0.06), (W * 0.45, -0.01), (W, 0.25)],
		h.stem(W),
	]
	L["v"] = [h.head(0.0, 1.0) + [(0.02, 0.6), (W * 0.48, 0.0), "|", (W - 0.02, 0.7), (W + 0.04, 0.96), (W + 0.12, 1.0)]]
	L["w"] = [
		h.head(0.0, 1.0) + [(0.02, 0.6), (W * 0.48, 0.0), "|", (W * 0.92, 0.84), "|", (W * 1.45, 0.0), "|", (2 * W - 0.04, 0.7), (2 * W + 0.02, 0.96), (2 * W + 0.1, 1.0)],
	]
	L["x"] = [h.head(0.0, 1.0) + [(W * 0.55, 0.45), (W, 0.0)], [(W, 1.0), (W * 0.45, 0.55), (0.0, 0.0)]]
	L["y"] = [
		h.head(0.0, 1.0) + [(0.0, 0.3), (0.06, 0.06), (W * 0.45, -0.01), (W, 0.25)],
		h.head(W, 1.0) + [(W, -0.12), (W - 0.12, Dn + 0.04), (0.1, Dn + 0.01), (-0.04, Dn + 0.14)],
	]
	L["z"] = [poly((0.02, 0.98), (W, 0.98), (0.0, 0.02), (W + 0.02, 0.02))]
	return L


def round_capitals(h):
	"""Gothic capitals: round forms, with a hairline doubling the left of
	the round letters, for the round hands."""
	C, W = h.cap, h.w * 1.4
	f = h.foot
	d = lambda x0, x1: [(x0, 0.32), (x1, C - 0.32)]  # a doubling hairline
	K = {}
	K["A"] = [[(-0.08, 0.1), (0.0, 0.02), (0.1, 0.24), (0.3, C - 0.2), (0.44, C + 0.02), "|"] + [(0.5, C - 0.2), (0.56, 0.4)] + f(0.58)[1:], [(0.14, 0.6), (0.54, 0.6)]]
	K["B"] = [
		h.stem(0.0, C, foot=False),
		[(0.0, C), (0.3, C + 0.02), (0.48, C - 0.2), (0.42, 0.86), (0.16, 0.76), (0.0, 0.76)],
		[(0.16, 0.76), (0.46, 0.68), (0.56, 0.36), (0.44, 0.04), (0.16, -0.02), (0.0, 0.04)],
	]
	K["C"] = [[(W, C - 0.24), (W * 0.58, C + 0.02), (0.06, C - 0.3), (0.0, C * 0.5), (0.08, 0.2), (W * 0.52, -0.02), (W + 0.04, 0.2)], d(0.17, 0.16)]
	K["D"] = [
		h.stem(0.0, C, foot=False),
		[(0.0, C), (W * 0.55, C + 0.02), (W + 0.04, C - 0.36), (W + 0.06, C * 0.45), (W * 0.8, 0.12), (W * 0.4, -0.02), (0.0, 0.02)],
	]
	K["E"] = [[(W, C - 0.24), (W * 0.58, C + 0.02), (0.06, C - 0.3), (0.0, C * 0.5), (0.08, 0.2), (W * 0.52, -0.02), (W + 0.04, 0.2)], [(0.04, 0.74), (W * 0.72, 0.74)], d(0.17, 0.16), [(W, C - 0.24), (W - 0.02, C - 0.5)]]
	K["F"] = [h.stem(0.0, C), [(0.0, C), (W - 0.04, C), (W + 0.04, C - 0.16)], [(0.0, 0.74), (W * 0.7, 0.74)]]
	K["G"] = [[(W, C - 0.24), (W * 0.58, C + 0.02), (0.06, C - 0.3), (0.0, C * 0.5), (0.08, 0.2), (W * 0.52, -0.02), (W + 0.04, 0.2), (W + 0.04, 0.6), "|", (W * 0.6, 0.62)], d(0.17, 0.16)]
	K["H"] = [h.stem(0.0, C), h.stem(W, C), [(0.0, C * 0.54), (W, C * 0.54)]]
	K["I"] = [h.stem(0.0, C)]
	K["J"] = [h.head(0.04, C) + [(0.04, 0.1), (-0.04, -0.22), (-0.22, -0.28)]]
	K["K"] = [h.stem(0.0, C), [(W, C), (0.05, 0.62), "|", (0.16, 0.72), (W * 0.8, 0.2)] + f(W)[1:]]
	K["L"] = [h.head(0.04, C) + [(0.04, 0.2), (0.12, 0.02), (W * 0.6, 0.0), (W, 0.02), (W + 0.06, 0.12)]]
	m = W * 0.72
	K["M"] = [h.stem(0.0, C), h.arch(0.0, m, foot=False, top=C), h.arch(m, 2 * m, top=C)]
	K["N"] = [h.stem(0.0, C, foot=False), [(0.0, C), "|", (W, 0.0), "|", (W, C), (W + 0.08, C + 0.04)]]
	K["O"] = [h.bowl(0.0, W + 0.06, top=C), d(0.17, 0.16)]
	K["P"] = [h.stem(0.0, C, -0.1, foot=False), [(0.0, C), (W * 0.6, C + 0.02), (W + 0.02, C - 0.3), (W * 0.7, 0.66), (0.0, 0.62)]]
	K["Q"] = [h.bowl(0.0, W + 0.06, top=C), d(0.17, 0.16), [(W * 0.5, 0.02), (W * 0.8, -0.24), (W + 0.18, -0.2)]]
	K["R"] = [h.stem(0.0, C), [(0.0, C), (W * 0.6, C + 0.02), (W + 0.02, C - 0.3), (W * 0.7, 0.66), (0.0, 0.62)], [(W * 0.4, 0.64), (W * 0.85, 0.16)] + f(W * 0.9)[1:]]
	K["S"] = [[(W - 0.04, C - 0.2), (W * 0.5, C + 0.02), (0.06, C - 0.24), (0.1, C * 0.6), (W * 0.55, C * 0.48), (W + 0.04, 0.3), (W * 0.8, 0.02), (W * 0.35, -0.02), (-0.02, 0.16)]]
	K["T"] = [[(-0.08, C - 0.16), (0.04, C), (W + 0.1, C), (W + 0.16, C - 0.14)], [(W * 0.52, C)] + [(W * 0.52, 0.4)] + f(W * 0.52)[1:]]
	K["U"] = [h.head(0.0, C) + [(0.0, 0.3), (0.08, 0.05), (W * 0.5, -0.01), (W, 0.25)], h.stem(W, C)]
	K["V"] = [h.head(0.0, C) + [(0.04, C * 0.6), (W * 0.5, 0.0), "|", (W - 0.02, C * 0.7), (W + 0.04, C - 0.04), (W + 0.12, C)]]
	K["W"] = [h.head(0.0, C) + [(0.04, C * 0.6), (W * 0.42, 0.0), "|", (W * 0.8, C * 0.75), "|", (W * 1.2, 0.0), "|", (W * 1.6 - 0.02, C * 0.7), (W * 1.6 + 0.04, C - 0.04), (W * 1.6 + 0.12, C)]]
	K["X"] = [h.head(0.0, C) + [(W * 0.55, C * 0.45), (W, 0.0)], [(W, C), (W * 0.45, C * 0.55), (0.0, 0.0)]]
	K["Y"] = [h.head(0.0, C) + [(W * 0.5, C * 0.5)], [(W, C), (W * 0.5, C * 0.5), (W * 0.5, 0.3)] + f(W * 0.5)[1:]]
	K["Z"] = [poly((0.02, C - 0.02), (W, C - 0.02), (0.0, 0.02), (W + 0.04, 0.02)), [(0.14, C * 0.5), (W - 0.1, C * 0.5)]]
	return K


def round_figures(h):
	"""Old-style figures: 0, 1 and 2 at the x-height, 6 and 8 rising, 3,
	4, 5, 7 and 9 falling, as a book hand's are."""
	W = h.w * 0.95
	return {
		"0": [h.bowl(0.0, W)],
		"1": [h.stem(0.0)],
		"2": [[(0.0, 0.74), (W * 0.45, 1.01), (W, 0.76), (W * 0.6, 0.38), (0.0, 0.02), "|", (W * 0.5, 0.06), (W + 0.04, 0.02)]],
		"3": [[(0.0, 0.84), (W * 0.45, 1.01), (W, 0.8), (W * 0.4, 0.4), (W, 0.1), (W * 0.9, -0.3), (W * 0.4, -0.5), (-0.02, -0.38)]],
		"4": [poly((W * 0.75, -0.5), (W * 0.75, 1.0), (-0.02, 0.12), (W + 0.1, 0.12))],
		"5": [[(W, 1.0), "|", (0.08, 1.0), "|", (0.04, 0.5), (W * 0.6, 0.48), (W, 0.1), (W * 0.9, -0.3), (W * 0.4, -0.5), (-0.02, -0.38)]],
		"6": [[(W, h.asc - 0.1), (W * 0.5, h.asc), (0.04, 1.0), (0.0, 0.4), (0.12, 0.0), (W * 0.6, -0.01), (W, 0.3), (W * 0.7, 0.66), (0.0, 0.46)]],
		"7": [[(0.0, 1.0), "|", (W + 0.04, 1.0), "|", (W * 0.3, -0.5)]],
		"8": [[(W * 0.5, 0.7), (0.06, 1.0), (W * 0.2, h.asc - 0.04), (W * 0.65, h.asc), (W - 0.04, 1.2), (W * 0.5, 0.7), (0.0, 0.35), (W * 0.3, 0.0), (W * 0.8, 0.02), (W, 0.36), (W * 0.5, 0.7)]],
		"9": [[(W, 0.6), (W * 0.5, 0.44), (0.0, 0.62), (W * 0.2, 1.0), (W * 0.75, 1.0), (W, 0.6), (W * 0.9, -0.2), (W * 0.4, -0.5), (-0.02, -0.38)]],
	}


def round_marks(h):
	C = h.cap
	return {
		".": [h.dot(0.0, 0.05)],
		",": [[(0.0, 0.1), (0.04, 0.02), (0.0, -0.12), (-0.08, -0.24)]],
		";": [h.dot(0.0, 0.72), [(0.0, 0.1), (0.04, 0.02), (0.0, -0.12), (-0.08, -0.24)]],
		":": [h.dot(0.0, 0.72), h.dot(0.0, 0.05)],
		"!": [[(-0.02, C), (0.0, 0.4)], h.dot(0.0, 0.05)],
		"?": [[(0.0, C - 0.2), (0.2, C + 0.02), (0.38, C - 0.2), (0.3, C - 0.5), (0.16, 0.66), (0.16, 0.38)], h.dot(0.16, 0.05)],
		"'": [[(0.04, C + 0.02), (0.06, C - 0.06), (0.0, C - 0.28)]],
		"’": [[(0.04, C + 0.02), (0.06, C - 0.06), (0.0, C - 0.28)]],
		"‘": [[(0.04, C - 0.28), (0.0, C - 0.2), (0.02, C + 0.04)]],
		"\"": [[(0.02, C + 0.02), (0.0, C - 0.26)], [(0.18, C + 0.02), (0.16, C - 0.26)]],
		"-": [[(0.0, 0.5), (0.32, 0.54)]],
		"—": [[(0.0, 0.5), (0.9, 0.52)]],
		"(": [[(0.18, C + 0.08), (0.0, C - 0.4), (0.0, -0.04), (0.18, -0.34)]],
		")": [[(0.0, C + 0.08), (0.18, C - 0.4), (0.18, -0.04), (0.0, -0.34)]],
		"&": [[(W, 0.0), "|", (0.06, C - 0.3), (0.2, C + 0.02), (0.36, C - 0.24), (0.0, 0.5), (0.08, 0.04), (0.32, -0.02), (0.56, 0.36)] for W in [0.5]],
	}


ROTUNDA = Hand(w=0.42, asc=1.42, desc=-0.45, entry=0.1, hook=0.09, branch=0.66, cap=1.36)
MISSAL = Hand(w=0.4, asc=1.55, desc=-0.5, entry=0.07, hook=0.08, branch=0.62, cap=1.4)
ITALIC = Hand(w=0.36, asc=1.6, desc=-0.55, entry=0.07, hook=0.1, branch=0.4, cap=1.45, italic=True)


# ---- jagged capitals: the Missal's display face ----
#
# Thick stems and bowls for a nib held nearly flat (its thin stroke runs
# just above the horizontal), and sharp spurs where strokes end: a flick of
# the nib along its edge.

JC = 1.43  # plain's cap height, in x-heights


def spur(x, y, dx=-0.12, dy=-0.04):
	"""A hairline flick ending at (x, y), from dx, dy away."""
	return [(x + dx, y + dy), (x, y)]


def jstem(x, top=JC, bottom=0.0):
	"""A stem with a spur at its head and a wedge at its foot."""
	return poly((x - 0.13, top - 0.06), (x, top), (x, bottom + 0.06), (x + 0.12, bottom - 0.02))


JAGGED = {
	"A": [
		poly((-0.1, JC - 0.12), (0.04, JC), (0.12, JC - 0.08)) + [(0.36, JC * 0.55), (0.62, 0.1)] + ["|", (0.76, -0.02)],
		[(0.42, JC * 0.46), (0.16, JC * 0.44), (0.0, 0.24), (0.08, 0.0), (0.3, 0.04), (0.44, 0.2)],
	],
	"B": [
		jstem(0.0),
		[(0.0, JC), (0.36, JC + 0.02), (0.54, JC - 0.2), (0.44, 0.84), (0.16, 0.76), (0.0, 0.76)],
		[(0.16, 0.76), (0.52, 0.68), (0.62, 0.36), (0.48, 0.04), (0.2, -0.02), (0.0, 0.02)],
	],
	"C": [
		[(0.66, JC - 0.34), (0.62, JC - 0.1), (0.38, JC + 0.02), (0.06, JC - 0.32), (0.0, JC * 0.5), (0.08, 0.2), (0.38, -0.02), (0.64, 0.14), (0.68, 0.36)],
	],
	"D": [
		[(0.04, JC * 0.62), (0.0, 0.3), (0.12, 0.02), (0.38, -0.02), (0.62, 0.2), (0.66, 0.66), (0.5, 1.06), (0.16, JC), (-0.12, JC + 0.08)],
		[(0.04, JC * 0.62), (0.3, JC * 0.66), (0.54, JC * 0.6)],
	],
	"E": [
		[(0.62, JC - 0.3), (0.6, JC - 0.08), (0.36, JC + 0.02), (0.06, JC - 0.32), (0.0, JC * 0.5), (0.08, 0.2), (0.36, -0.02), (0.62, 0.14), (0.66, 0.34)],
		poly((0.06, 0.74), (0.44, 0.74), (0.48, 0.9)),
	],
	"F": [jstem(0.0), poly((0.0, JC), (0.52, JC), (0.6, JC - 0.24)), poly((0.0, 0.74), (0.4, 0.74), (0.44, 0.88))],
	"G": [
		[(0.66, JC - 0.34), (0.62, JC - 0.1), (0.38, JC + 0.02), (0.06, JC - 0.32), (0.0, JC * 0.5), (0.08, 0.2), (0.38, -0.02), (0.62, 0.12)],
		[(0.62, 0.12), (0.66, 0.4), (0.58, 0.7), "|", (0.4, 0.62)],
	],
	"H": [jstem(0.0), [(0.0, 0.72), (0.2, 0.96), (0.52, 0.96), (0.62, 0.7), (0.62, 0.06), (0.5, -0.12), (0.34, -0.16)]],
	"I": [jstem(0.0)],
	"J": [poly((-0.13, JC - 0.06), (0.0, JC), (0.0, 0.1)) + [(-0.08, -0.12), (-0.3, -0.2)]],
	"K": [jstem(0.0), [(0.62, JC), (0.04, 0.62)], poly((0.18, 0.74), (0.56, 0.08), (0.7, -0.02))],
	"L": [poly((-0.13, JC - 0.06), (0.0, JC), (0.0, 0.04), (0.5, 0.04), (0.64, 0.26))],
	"M": [
		poly((-0.06, -0.02), (0.06, 0.1), (0.06, JC), (0.42, 0.2), (0.78, JC), (0.78, 0.06), (0.9, -0.02)),
	],
	"N": [poly((-0.06, -0.02), (0.06, 0.1), (0.06, JC - 0.04), "|", (0.62, 0.0), (0.62, JC), (0.74, JC + 0.06))],
	"O": [[(0.34, JC + 0.02), (0.04, JC - 0.32), (0.0, JC * 0.5), (0.08, 0.2), (0.34, -0.02), (0.62, 0.2), (0.68, JC * 0.5), (0.62, JC - 0.3), (0.34, JC + 0.02)]],
	"P": [jstem(0.0, bottom=-0.08), [(0.0, JC), (0.36, JC + 0.02), (0.6, JC - 0.3), (0.44, 0.66), (0.0, 0.62)]],
	"Q": [
		[(0.34, JC + 0.02), (0.04, JC - 0.32), (0.0, JC * 0.5), (0.08, 0.2), (0.34, -0.02), (0.62, 0.2), (0.68, JC * 0.5), (0.62, JC - 0.3), (0.34, JC + 0.02)],
		[(0.28, 0.1), (0.5, -0.22), (0.78, -0.2)],
	],
	"R": [
		jstem(0.0),
		[(0.0, JC), (0.36, JC + 0.02), (0.6, JC - 0.3), (0.44, 0.66), (0.0, 0.62)],
		poly((0.28, 0.64), (0.58, 0.08), (0.72, -0.02)),
	],
	"S": [[(0.58, JC - 0.34), (0.56, JC - 0.08), (0.3, JC + 0.02), (0.04, JC - 0.26), (0.12, JC * 0.6), (0.48, JC * 0.44), (0.62, 0.3), (0.46, 0.0), (0.16, -0.02), (0.0, 0.1), (-0.02, 0.36)]],
	"T": [
		poly((-0.12, JC - 0.3), (-0.06, JC), (0.74, JC), (0.8, JC - 0.3)),
		[(0.34, JC), (0.1, JC * 0.6), (0.12, 0.24), (0.36, -0.02), (0.64, 0.1), (0.68, 0.34)],
	],
	"U": [
		poly((-0.13, JC - 0.06), (0.0, JC)) + [(0.0, 0.3), (0.1, 0.04), (0.32, -0.02), (0.6, 0.22)],
		jstem(0.62),
	],
	"V": [poly((-0.12, JC - 0.06), (0.0, JC), (0.34, -0.02), (0.68, JC), (0.78, JC + 0.04))],
	"W": [poly((-0.12, JC - 0.06), (0.0, JC), (0.26, -0.02), (0.5, JC * 0.8), (0.74, -0.02), (1.0, JC), (1.1, JC + 0.04))],
	"X": [poly((-0.12, JC - 0.06), (0.0, JC), (0.62, 0.06), (0.74, -0.02)), poly((0.66, JC), (0.0, 0.0), (-0.1, 0.06))],
	"Y": [poly((-0.12, JC - 0.06), (0.0, JC), (0.32, 0.66)), poly((0.66, JC), (0.32, 0.66), (0.32, 0.06), (0.44, -0.02))],
	"Z": [poly((0.0, JC - 0.3), (0.06, JC), (0.62, JC), (0.0, 0.0), (0.62, 0.0), (0.68, 0.3)), poly((0.14, 0.7), (0.5, 0.7))],
}


# ---- Lombardic versals ----
#
# The coloured capitals of manuscripts, drawn as scribes drew them: the
# letter's thick strokes outlined and flooded, its thin ones in the pen.
# Each thick stroke here is a centreline swelled into a closed shape and
# laid flat (a fill part of its own, so where they overlap they join);
# the hairlines are the glyph's strokes.

LC = 1.43


def swell(stroke, thick, thin=0.03, waist=False):
	"""A closed shape round a smooth centreline: thick across its middle
	and thin at its ends (a crescent), or, waist set, thick at its ends and
	thinner across its middle (a stem)."""
	pts = _sample(spline(stroke), 12)
	n = len(pts)
	left, right = [], []
	for i, p in enumerate(pts):
		a, b = pts[max(i - 1, 0)], pts[min(i + 1, n - 1)]
		dx, dy = b[0] - a[0], b[1] - a[1]
		k = math.hypot(dx, dy) or 1.0
		nx, ny = -dy / k, dx / k
		t = i / (n - 1)
		if waist:
			w = thick - (thick - thin) * math.sin(math.pi * t) ** 0.8
		else:
			w = thin + (thick - thin) * math.sin(math.pi * t) ** 0.7
		left.append((p[0] + nx * w / 2, p[1] + ny * w / 2))
		right.append((p[0] - nx * w / 2, p[1] - ny * w / 2))
	right.reverse()
	return left + ["|", right[0], "|"] + right[1:] + ["|", left[0]]


def lomb(thick, hair):
	"""A versal: its thick strokes swelled and laid flat, its hairlines
	drawn."""
	return {"fills": thick, "hairlines": hair}


def lstem(x, top=LC, bottom=0.0):
	return swell([(x, top), (x, bottom)], 0.3, 0.2, waist=True)


def serif(x, y, w=0.2):
	return [(x - w, y), (x + w, y)]


LOMBARDIC = {
	"A": lomb(
		[swell([(0.66, LC), (0.3, LC * 0.75), (0.0, 0.3), (0.06, 0.0)], 0.34), lstem(0.7)],
		[serif(0.62, LC, 0.16), serif(0.72, 0.0, 0.16), [(0.12, 0.6), (0.7, 0.6)], [(0.06, 0.0), (-0.1, 0.06)]],
	),
	"B": lomb(
		[lstem(0.0), swell([(0.12, LC), (0.5, LC - 0.2), (0.12, 0.76)], 0.26), swell([(0.12, 0.76), (0.66, 0.4), (0.12, 0.0)], 0.32)],
		[serif(0.0, LC), serif(0.0, 0.0), [(0.0, LC), (0.12, LC)], [(0.0, 0.0), (0.12, 0.0)]],
	),
	"C": lomb(
		[swell([(0.62, LC - 0.08), (0.1, LC - 0.2), (0.0, LC / 2), (0.1, 0.2), (0.62, 0.08)], 0.36)],
		[[(0.62, LC - 0.08), (0.66, LC - 0.5)], [(0.62, 0.08), (0.66, 0.4)]],
	),
	"D": lomb(
		[swell([(0.3, LC - 0.02), (0.0, LC / 2), (0.3, 0.02)], 0.3), swell([(0.3, LC - 0.02), (0.72, LC / 2), (0.3, 0.02)], 0.26)],
		[[(0.3, LC - 0.02), (0.06, LC + 0.16), (-0.12, LC + 0.08)]],
	),
	"E": lomb(
		[swell([(0.62, LC - 0.08), (0.1, LC - 0.2), (0.0, LC / 2), (0.1, 0.2), (0.62, 0.08)], 0.36), swell([(0.16, LC / 2), (0.5, LC / 2)], 0.12, 0.05)],
		[[(0.62, LC - 0.08), (0.62, 0.08)]],
	),
	"F": lomb(
		[lstem(0.06), swell([(0.06, LC - 0.06), (0.66, LC - 0.06)], 0.14, 0.06), swell([(0.06, 0.74), (0.5, 0.74)], 0.12, 0.05)],
		[serif(0.06, 0.0), [(0.66, LC - 0.06), (0.68, LC - 0.4)]],
	),
	"G": lomb(
		[swell([(0.62, LC - 0.08), (0.1, LC - 0.2), (0.0, LC / 2), (0.1, 0.2), (0.62, 0.08)], 0.36), swell([(0.62, 0.08), (0.66, 0.56)], 0.16, 0.06)],
		[[(0.62, LC - 0.08), (0.66, LC - 0.5)], [(0.66, 0.56), (0.42, 0.6)]],
	),
	"H": lomb(
		[lstem(0.0), swell([(0.06, 0.76), (0.6, 0.86), (0.66, 0.3), (0.4, 0.0)], 0.3)],
		[serif(0.0, LC), serif(0.0, 0.0), [(0.4, 0.0), (0.26, 0.08)]],
	),
	"I": lomb([lstem(0.0)], [serif(0.0, LC), serif(0.0, 0.0)]),
	"J": lomb([swell([(0.1, LC), (0.12, 0.3), (-0.08, -0.2), (-0.3, -0.24)], 0.32, 0.04)], [serif(0.1, LC)]),
	"K": lomb(
		[lstem(0.0), swell([(0.08, 0.7), (0.62, 0.16), (0.74, 0.0)], 0.26)],
		[serif(0.0, LC), serif(0.0, 0.0), [(0.66, LC), (0.08, 0.66)], serif(0.66, LC, 0.12)],
	),
	"L": lomb(
		[lstem(0.06), swell([(0.06, 0.06), (0.4, 0.04), (0.66, 0.0)], 0.16, 0.06)],
		[serif(0.06, LC), [(0.66, 0.0), (0.7, 0.3)]],
	),
	"M": lomb(
		[swell([(0.42, LC), (0.0, LC * 0.6), (0.06, 0.0)], 0.32), lstem(0.42), swell([(0.42, LC), (0.86, LC * 0.6), (0.8, 0.0)], 0.32)],
		[serif(0.42, 0.0, 0.14), [(0.06, 0.0), (-0.08, 0.06)], [(0.8, 0.0), (0.94, 0.06)], [(0.0, LC), (0.84, LC)]],
	),
	"N": lomb(
		[lstem(0.0), swell([(0.04, LC), (0.66, 0.0)], 0.3), lstem(0.7)],
		[serif(0.0, LC), serif(0.0, 0.0), serif(0.7, LC), serif(0.7, 0.0)],
	),
	"O": lomb([swell([(0.34, LC), (0.0, LC / 2), (0.34, 0.0)], 0.34), swell([(0.34, LC), (0.68, LC / 2), (0.34, 0.0)], 0.34)], []),
	"P": lomb(
		[lstem(0.0, bottom=-0.04), swell([(0.1, LC), (0.62, LC - 0.32), (0.1, 0.62)], 0.3)],
		[serif(0.0, LC), serif(0.0, -0.04)],
	),
	"Q": lomb(
		[swell([(0.34, LC), (0.0, LC / 2), (0.34, 0.0)], 0.34), swell([(0.34, LC), (0.68, LC / 2), (0.34, 0.0)], 0.34), swell([(0.3, 0.04), (0.56, -0.22), (0.84, -0.2)], 0.16, 0.04)],
		[],
	),
	"R": lomb(
		[lstem(0.0), swell([(0.1, LC), (0.62, LC - 0.32), (0.1, 0.62)], 0.3), swell([(0.2, 0.64), (0.58, 0.12), (0.74, 0.0)], 0.26)],
		[serif(0.0, LC), serif(0.0, 0.0)],
	),
	"S": lomb(
		[swell([(0.56, LC - 0.12), (0.12, LC - 0.1), (0.08, LC * 0.65), (0.5, LC * 0.38), (0.54, 0.12), (0.04, 0.06)], 0.34)],
		[[(0.56, LC - 0.12), (0.6, LC - 0.44)], [(0.04, 0.06), (0.0, 0.36)]],
	),
	"T": lomb(
		[swell([(-0.06, LC - 0.04), (0.4, LC + 0.02), (0.82, LC - 0.04)], 0.14, 0.06), swell([(0.42, LC - 0.04), (0.06, LC * 0.55), (0.18, 0.08), (0.6, 0.06)], 0.36)],
		[[(-0.06, LC - 0.04), (-0.08, LC - 0.36)], [(0.82, LC - 0.04), (0.84, LC - 0.36)], [(0.6, 0.06), (0.66, 0.34)]],
	),
	"U": lomb(
		[swell([(0.04, LC), (0.0, LC * 0.4), (0.3, 0.0), (0.64, 0.3)], 0.34), lstem(0.7)],
		[serif(0.04, LC), serif(0.7, LC), serif(0.7, 0.0)],
	),
	"V": lomb([swell([(0.0, LC), (0.38, 0.0)], 0.3)], [[(0.38, 0.0), (0.76, LC)], serif(0.0, LC), serif(0.76, LC, 0.12)]),
	"W": lomb(
		[swell([(0.0, LC), (0.3, 0.0)], 0.3), swell([(0.52, LC), (0.82, 0.0)], 0.3)],
		[[(0.3, 0.0), (0.52, LC)], [(0.82, 0.0), (1.06, LC)], serif(0.0, LC), serif(0.52, LC, 0.14), serif(1.06, LC, 0.12)],
	),
	"X": lomb([swell([(0.0, LC), (0.7, 0.0)], 0.3)], [[(0.7, LC), (0.0, 0.0)], serif(0.0, LC), serif(0.7, 0.0), serif(0.7, LC, 0.12), serif(0.0, 0.0, 0.12)]),
	"Y": lomb([swell([(0.0, LC), (0.38, 0.6)], 0.28), lstem(0.38, 0.6)], [[(0.76, LC), (0.38, 0.6)], serif(0.0, LC), serif(0.76, LC, 0.12), serif(0.38, 0.0)]),
	"Z": lomb(
		[swell([(0.66, LC - 0.04), (0.0, 0.04)], 0.3)],
		[[(0.0, LC - 0.3), (0.02, LC - 0.04), (0.66, LC - 0.04)], [(0.0, 0.04), (0.66, 0.04), (0.68, 0.32)]],
	),
}


def lombardic_glyph(g, f):
	"""The glyph's parts: its hairlines, and each thick stroke a fill part."""
	parts = {"hairlines": path(g["hairlines"], f)} if g["hairlines"] else {}
	for i, shape in enumerate(g["fills"]):
		parts["fill_%d" % (i + 1)] = path([shape], f)
	return parts


def placed(strokes, slant=0.0, wide=1.0):
	"""X-heights to glyph units: plain's baseline and x-height, centred,
	leaning forward by slant (across per up) and wide times as wide."""
	xs = [wide * p[0] + slant * p[1] for s in strokes for p in s if p != "|"]
	cx = (min(xs) + max(xs)) / 2
	return lambda p: ((wide * p[0] + slant * p[1] - cx) * X_HEIGHT, BASELINE - p[1] * X_HEIGHT)


def rotunda():
	"""Textura's lower case drawn round, with round capitals, a round T
	among them."""
	global ROUND
	ROUND = True
	letters = broken_letters()
	ROUND = False
	caps = round_capitals(ROUNDA_CAPS)
	C, W = ROUNDA_CAPS.cap, ROUNDA_CAPS.w * 1.4
	caps["T"] = [
		[(-0.1, C - 0.2), (0.02, C - 0.02), (W * 0.5, C + 0.02), (W + 0.12, C - 0.02), (W + 0.18, C - 0.16)],
		[(W * 0.45, C), (W * 0.1, C * 0.62), (W * 0.08, 0.3), (W * 0.4, -0.02), (W * 0.9, 0.06), (W + 0.04, 0.22)],
	]
	return {**letters, **caps, **TEXTURA_FIGURES, **TEXTURA_MARKS}


ROUNDA_CAPS = ROTUNDA


def hand(h):
	return {**round_letters(h), **round_capitals(h), **round_figures(h), **round_marks(h)}


# Each face: its glyphs, its settings, how far it leans (across per up) and
# how much wider than drawn it's set. The capitals' faces fall back to
# none with lower case, so their lower case is set in capitals.
FACES = {
	"blackletter": ({**TEXTURA, **TEXTURA_CAPITALS, **TEXTURA_FIGURES, **TEXTURA_MARKS},
		{"character_padding": 0.15, "space_width": 0.36, "fallback": "plain", "glyph_padding": {".": 0.1, ",": 0.1}}, 0.0, 1.0),
	"rotunda": (rotunda(), {"character_padding": 0.12, "space_width": 0.32, "fallback": "plain"}, 0.0, 1.12),
	"missal_hand": (hand(MISSAL), {"character_padding": 0.13, "space_width": 0.34, "fallback": "plain"}, 0.0, 1.0),
	"missal_italic": (hand(ITALIC), {"character_padding": 0.1, "space_width": 0.32, "fallback": "plain"}, 0.2, 1.0),
	"jagged_caps": ({**JAGGED, **TEXTURA_FIGURES, **TEXTURA_MARKS}, {"character_padding": 0.16, "space_width": 0.42}, 0.0, 1.0),
}

# Faces of glyphs in parts.
PART_FACES = {
	"lombardic": (LOMBARDIC, {"character_padding": 0.16, "space_width": 0.5, "fallback": "jagged_caps"}),
}


if __name__ == "__main__":
	import sys
	here = os.path.dirname(os.path.abspath(__file__))
	glyphsets = os.path.join(sys.argv[1] if len(sys.argv) > 1 else os.path.join(here, "..", "webapp", "library", "glyphsets"))
	for name, (glyphs, settings, slant, wide) in FACES.items():
		out = os.path.join(glyphsets, name + ".json")
		write_glyphset(out, {**settings, "glyphs": {k: path(v, placed(v, slant, wide)) for k, v in glyphs.items()}})
		print("wrote", out)
	for name, (glyphs, settings) in PART_FACES.items():
		out = os.path.join(glyphsets, name + ".json")
		every = lambda g: g["fills"] + g["hairlines"]
		write_glyphset(out, {**settings, "glyphs": {k: lombardic_glyph(g, placed(every(g))) for k, g in glyphs.items()}})
		print("wrote", out)
