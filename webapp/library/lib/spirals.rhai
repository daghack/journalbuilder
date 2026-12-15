// Spirals, and circles packed into a shape to hold them: the panels of
// whorls that glyph walls break into. spiral(center, radius, o) draws one;
// pack(region, o) finds circles, biggest first, filling a closed shape;
// panel(region, o) puts a spiral in each, maybe a ring round it.
// import "lib/spirals" as spirals;
//   let box = new_rectangle(vec2(600, 800), 400, 600);
//   page.add(new_canvas().add(spirals::panel(box, #{ seed: 2 }), ink).add(box, ink));

import "lib/chance" as chance;

// An even spiral about `center`, wound from o.inner (0, its middle) out to
// `radius`, as a path. o: turns (4), angle (0, where it ends, 0 along +x),
// clockwise (true, winding out clockwise on the page).
fn spiral(center, radius, o) {
	let o = #{ turns: 4.0, angle: 0.0, clockwise: true, inner: 0.0 } + o;
	let steps = max((o.turns * 48.0).ceiling().to_int(), 8);
	let sign = if o.clockwise { 1.0 } else { -1.0 };
	let points = [];
	for k in 0..=steps {
		let t = k * 1.0 / steps;
		// Ending at o.angle on the outside.
		let a = o.angle - sign * (1.0 - t) * o.turns * 2.0 * PI();
		points.push(center + vec2(a.cos(), a.sin()) * (o.inner + (radius - o.inner) * t));
	}
	new_polyline(points)
}

// Circles packed into the closed shape `region`, none overlapping, the
// biggest room first, as #{ center, radius }: each as big as the room
// left, up to a size between o.sizes' (each circle's own cap picked by
// o.seed), until none of o.sizes[0] fit. o: sizes ([12, 90]), gap (4,
// between circles and from the edge), seed (0), count (300, at most).
fn pack(region, o) {
	let o = #{ sizes: [12.0, 90.0], gap: 4.0, seed: 0, count: 300 } + o;
	let lo = o.sizes[0];
	let hi = o.sizes[1];
	let b = region.bounds();
	let step = max(lo * 0.8, 2.0);
	// Places a circle might go, a little off a grid, with the room each
	// has: to the edge, then to each circle placed.
	let spots = [];
	let rows = (b.height / step).ceiling().to_int();
	let cols = (b.width / step).ceiling().to_int();
	for j in 0..=rows {
		for i in 0..=cols {
			let n = j * (cols + 1) + i;
			let at = b.min + vec2(i * step + chance::either_way(o.seed, n, 0) * step * 0.3, j * step + chance::either_way(o.seed, n, 1) * step * 0.3);
			if region.contains(at) {
				let room = region.distance_to(at) - o.gap;
				if room >= lo { spots.push(#{ at: at, room: room, cap: lo + (hi - lo) * chance::of(o.seed, n, 2) }); }
			}
		}
	}
	let circles = [];
	while circles.len() < o.count {
		// The spot with the most room, as much as its cap lets it take.
		let best = -1;
		let best_r = lo;
		for k in 0..spots.len() {
			let r = min(spots[k].room, max(spots[k].cap, lo));
			if r >= best_r { best = k; best_r = r; }
		}
		if best < 0 { break; }
		let c = spots[best].at;
		circles.push(#{ center: c, radius: best_r });
		let kept = [];
		for s in spots {
			s.room = min(s.room, (s.at - c).length() - best_r - o.gap);
			if s.room >= lo { kept.push(s); }
		}
		spots = kept;
	}
	circles
}

// A panel of spirals: circles packed into `region` (pack's options), a
// spiral in each, wound one way or the other, its turns as far apart as
// o.spacing (6), and a ring round each where o.rings (true). A path.
fn panel(region, o) {
	let o = #{ spacing: 6.0, rings: true, seed: 0 } + o;
	let path = new_path();
	let k = 0;
	for c in pack(region, o) {
		let inner = if o.rings { c.radius - o.spacing } else { c.radius };
		if o.rings { path.append(new_circle(c.center, c.radius)); }
		if inner > o.spacing {
			path.append(spiral(c.center, inner, #{
				turns: max(inner / o.spacing, 1.0),
				angle: chance::of(o.seed, k, 3) * 2.0 * PI(),
				clockwise: chance::of(o.seed, k, 4) < 0.5,
			}));
		}
		k += 1;
	}
	path
}
