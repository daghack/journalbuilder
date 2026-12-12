// Every Way: the engine its labyrinths are built and written with.
//
// A labyrinth here is a maze of cells, each a polygon (the squares of a
// grid, or the sectors of rings) whose sides are walls or open into the
// next cell, carved into a tree, so there is one way between any two
// cells. Walked from the gate with the left hand kept on the wall, the
// walker goes down every blind way on that hand and comes out at the far
// gate; the walls the hand goes along, in the order it goes along them,
// are where the text is written, a run of words to each stretch of wall,
// the glyphs' heads to the wall. The walls it doesn't touch are the other
// hand's: the way back out.
//
// import "lib/labyrinth" as maze;
//
//   let m = maze::carve(maze::grid(10, 12, 80.0, vec2(100, 200), ()), 7, #{});
//   m = maze::gate(m, 0, 0);
//   m = maze::gate(m, 119, 2);
//   let w = maze::walk(m, 0, 0, 119, 2);
//   let r = maze::runs(m, w.touched, 26.0, 18.0, #{});
//   page.add(r.path.fill_with_text(text, hand)[0]);

import "lib/chance" as chance;

// ---- cells ----

// A side of a cell, from a to b, going clockwise round the cell: a line.
fn line_side(a, b) {
	#{ a: a, b: b, arc: false, to: -1, back: -1 }
}

// A side along the circle about c of radius r, from the angle t0 to t1
// (up or down, as the cell's clockwise order has it).
fn arc_side(c, r, t0, t1) {
	#{ a: c + vec2(t0.cos(), t0.sin()) * r, b: c + vec2(t1.cos(), t1.sin()) * r, arc: true, c: c, r: r, t0: t0, t1: t1, to: -1, back: -1 }
}

// Cols by rows square cells, `size` across, the top left at `at`, numbered
// row by row; `keep` a function |col, row| saying which are in the maze
// (every one, for ()). Sides go top, right, bottom, left.
fn grid(cols, rows, size, at, keep) {
	let cells = [];
	let all = type_of(keep) == "()";
	for r in 0..rows {
		for c in 0..cols {
			let x0 = at.x + c * size;
			let y0 = at.y + r * size;
			let p = [vec2(x0, y0), vec2(x0 + size, y0), vec2(x0 + size, y0 + size), vec2(x0, y0 + size)];
			cells.push(#{
				out: if all { false } else { !keep.call(c, r) },
				centre: vec2(x0 + size / 2.0, y0 + size / 2.0), col: c, row: r,
				sides: [line_side(p[0], p[1]), line_side(p[1], p[2]), line_side(p[2], p[3]), line_side(p[3], p[0])],
			});
		}
	}
	for r in 0..rows {
		for c in 0..cols {
			let i = r * cols + c;
			if cells[i].out { continue; }
			if r > 0 && !cells[i - cols].out { cells[i].sides[0].to = i - cols; cells[i].sides[0].back = 2; }
			if c < cols - 1 && !cells[i + 1].out { cells[i].sides[1].to = i + 1; cells[i].sides[1].back = 3; }
			if r < rows - 1 && !cells[i + cols].out { cells[i].sides[2].to = i + cols; cells[i].sides[2].back = 0; }
			if c > 0 && !cells[i - 1].out { cells[i].sides[3].to = i - 1; cells[i].sides[3].back = 1; }
		}
	}
	#{ cells: cells, open: cells.map(|c| c.sides.map(|s| false)), cols: cols, rows: rows, size: size, at: at }
}

// The maze's cells (a grid's: straight sides only) moved to where f
// takes each point: turned, slanted, seen from above at an angle. f must
// keep each cell's sides going clockwise round it.
fn moved(m, f) {
	for c in 0..m.cells.len() {
		m.cells[c].centre = f.call(m.cells[c].centre);
		for s in 0..m.cells[c].sides.len() {
			m.cells[c].sides[s].a = f.call(m.cells[c].sides[s].a);
			m.cells[c].sides[s].b = f.call(m.cells[c].sides[s].b);
		}
	}
	m
}

// Rings of cells about `centre`: ring k (0 the innermost) from r0 + k *
// wide out to r0 + (k + 1) * wide, cut into counts[k] sectors (each count
// a whole multiple of the one inside it), the first sector starting at
// the angle `start` and going clockwise. A cell's sides go round it
// clockwise: its outer arc, cut in as many as the cells outside it, its
// clockwise edge, its inner arc, its other edge.
fn rings(centre, r0, wide, counts, start) {
	let cells = [];
	let first = [];
	let tau = 2.0 * PI();
	for k in 0..counts.len() {
		first.push(cells.len());
		let n = counts[k];
		let ri = r0 + k * wide;
		let ro = ri + wide;
		let split = if k + 1 < counts.len() { counts[k + 1] / n } else { 1 };
		for s in 0..n {
			let t0 = start + tau * s / n;
			let t1 = start + tau * (s + 1) / n;
			let sides = [];
			for j in 0..split {
				sides.push(arc_side(centre, ro, t0 + (t1 - t0) * j / split, t0 + (t1 - t0) * (j + 1) / split));
			}
			sides.push(line_side(centre + vec2(t1.cos(), t1.sin()) * ro, centre + vec2(t1.cos(), t1.sin()) * ri));
			sides.push(arc_side(centre, ri, t1, t0));
			sides.push(line_side(centre + vec2(t0.cos(), t0.sin()) * ri, centre + vec2(t0.cos(), t0.sin()) * ro));
			let tm = (t0 + t1) / 2.0;
			cells.push(#{ out: false, centre: centre + vec2(tm.cos(), tm.sin()) * (ri + ro) / 2.0, ring: k, sector: s, split: split, sides: sides });
		}
	}
	for k in 0..counts.len() {
		let n = counts[k];
		for s in 0..n {
			let i = first[k] + s;
			let split = cells[i].split;
			let j = first[k] + (s + 1) % n;
			let last = cells[j].sides.len() - 1;
			cells[i].sides[split].to = j;
			cells[i].sides[split].back = last;
			cells[j].sides[last].to = i;
			cells[j].sides[last].back = split;
			if k + 1 < counts.len() {
				for jj in 0..split {
					let o = first[k + 1] + s * split + jj;
					let inner = cells[o].split + 1;
					cells[i].sides[jj].to = o;
					cells[i].sides[jj].back = inner;
					cells[o].sides[inner].to = i;
					cells[o].sides[inner].back = jj;
				}
			}
		}
	}
	#{ cells: cells, open: cells.map(|c| c.sides.map(|s| false)), first: first, counts: counts, centre: centre, r0: r0, wide: wide }
}

// ---- carving ----

// Carves the maze into a tree from cell o.from (the first cell in it),
// growing the way it's carving most of the time and, o.branch of the
// time (0.1), from somewhere it has been, so the blind ways come off it
// as side passages; o.straight (0.3) is how much a way would rather run
// on than turn; o.hug (0) how often it goes where there's least room
// left (Warnsdorff's rule), filling its ground before it moves on, which
// leaves few blind ways. By the seed, the same every time.
fn carve(m, seed, o) {
	let cells = m.cells;
	let open = m.open;
	let seen = cells.map(|c| c.out);
	let from = o.from ?? -1;
	if from < 0 {
		from = 0;
		while cells[from].out { from += 1; }
	}
	let branch = o.branch ?? 0.1;
	let straight = o.straight ?? 0.3;
	let hug = o.hug ?? 0.0;
	let stack = [from];
	let came = [-1];
	seen[from] = true;
	let step = 0;
	while stack.len() > 0 {
		let at = stack.len() - 1;
		if chance::of(seed, step, 2) < branch { at = (chance::of(seed, step, 3) * stack.len()).floor().to_int(); }
		let c = stack[at];
		let ways = [];
		for s in 0..cells[c].sides.len() {
			let t = cells[c].sides[s].to;
			if t >= 0 && !seen[t] { ways.push(s); }
		}
		step += 1;
		if ways.len() == 0 {
			stack.remove(at);
			came.remove(at);
			continue;
		}
		let pick = ways[(chance::of(seed, step, 1) * ways.len()).floor().to_int()];
		// hugging: into the cell with the fewest ways on, so the way fills
		// the ground it's in before it leaves, and few ways are blind
		if chance::of(seed, step, 5) < hug {
			let fewest = 99;
			for s in ways {
				let t = cells[c].sides[s].to;
				let k = 0;
				for side in cells[t].sides { if side.to >= 0 && !seen[side.to] { k += 1; } }
				if k < fewest || (k == fewest && chance::of(seed, step * 7 + s, 6) < 0.5) { fewest = k; pick = s; }
			}
		}
		// running on: the side across from the one it came in by
		let ahead = came[at];
		if ahead >= 0 && chance::of(seed, step, 4) < straight {
			let n = cells[c].sides.len();
			for s in ways { if (s + n - ahead) % n == n / 2 { pick = s; } }
		}
		let t = cells[c].sides[pick].to;
		open[c][pick] = true;
		open[t][cells[c].sides[pick].back] = true;
		seen[t] = true;
		stack.push(t);
		came.push(cells[c].sides[pick].back);
	}
	m.open = open;
	m
}

// Opens side `s` of cell `c` to the outside: a gate. Gives the maze.
fn gate(m, c, s) {
	m.open[c][s] = true;
	m
}

// ---- walking ----

// The walk with the left hand on the wall, from cell c come in by its
// side e, until the hand comes to side stop_side of cell stop_cell (the
// far gate). Gives #{ touched, dead }: the walls the hand goes along, in
// order, each [cell, side]; and the blind ways' ends, in the order the
// walk comes to them, each #{ cell, at } (at: the end wall's place in
// touched).
fn walk(m, c, e, stop_cell, stop_side) {
	let touched = [];
	let dead = [];
	let guard = 0;
	loop {
		let n = m.cells[c].sides.len();
		let s = (e + 1) % n;
		let count = 0;
		while !(m.open[c][s] || (c == stop_cell && s == stop_side)) {
			touched.push([c, s]);
			count += 1;
			s = (s + 1) % n;
		}
		if count == n - 1 {
			// the end wall: of those touched, the one furthest from the way in
			let from = side_middle(m, c, e).at;
			let best = touched.len() - 1;
			let far = -1.0;
			for k in 0..count {
				let i = touched.len() - 1 - k;
				let dd = (side_middle(m, c, touched[i][1]).at - from).length();
				if dd > far + 0.5 { far = dd; best = i; }
			}
			dead.push(#{ cell: c, at: best });
		}
		if c == stop_cell && s == stop_side { break; }
		let side = m.cells[c].sides[s];
		if side.to < 0 { throw `labyrinth::walk: walked out of the maze at cell ${c}, side ${s}`; }
		c = side.to;
		e = side.back;
		guard += 1;
		if guard > 200000 { throw "labyrinth::walk: lost"; }
	}
	#{ touched: touched, dead: dead }
}

// ---- writing along the walls ----

// The way a side runs at its start (end false) or end (end true).
fn heading(side, end) {
	if !side.arc { return (side.b - side.a).normalized(); }
	let t = if end { side.t1 } else { side.t0 };
	if side.t1 > side.t0 { vec2(-t.sin(), t.cos()) } else { vec2(t.sin(), -t.cos()) }
}

// Whether side `next` runs straight on from `last`, a stretch so far.
fn runs_on(last, next) {
	if last.arc != next.arc { return false; }
	if (last.b - next.a).length() > 0.5 { return false; }
	if !last.arc { return heading(last, true).dot(heading(next, false)) > 0.999; }
	(last.c - next.c).length() < 0.5 && (last.r - next.r).abs() < 0.5 && (last.t1 > last.t0) == (next.t1 > next.t0)
}

// The walls touched as runs of writing: each stretch of wall the hand
// goes along without turning, set off from the wall by d into the way and
// cut at its ends so that glyphs h high at a corner don't meet. Runs
// shorter than o.least (1.3 h) are left bare, and so are the walls at
// o.bare (places in touched: the blind ways' end walls), the runs beside
// them stopping o.room (h) further off. Gives #{ path, runs }: the
// runs as one path, a subpath each in walking order, the glyphs' heads to
// the wall; and each run's #{ start, end, length, first, last } (first
// and last: its places in touched).
fn runs(m, touched, d, h, o) {
	let gap = o.gap ?? 3.0;
	let least = o.least ?? h * 1.3;
	let bare = o.bare ?? [];
	let room = o.room ?? h;
	let stretches = [];
	for i in 0..touched.len() {
		let side = m.cells[touched[i][0]].sides[touched[i][1]];
		if stretches.len() > 0 {
			let k = stretches.len() - 1;
			if runs_on(stretches[k], side) {
				stretches[k].b = side.b;
				// across the circle's seam the angles jump a whole turn:
				// carry the stretch's on from where it is
				if side.arc { stretches[k].t1 = side.t1 + (stretches[k].t1 - side.t0); }
				stretches[k].last = i;
				continue;
			}
		}
		let s = side;
		s.first = i;
		s.last = i;
		stretches.push(s);
	}
	let n = stretches.len();
	// how each corner turns: 1 right (into a corner), -1 left (round a
	// wall's end), 0 at the gates
	let turns = [];
	for i in 0..n + 1 {
		if i == 0 || i == n { turns.push(0); continue; }
		let u = heading(stretches[i - 1], true);
		let v = heading(stretches[i], false);
		let cross = u.x * v.y - u.y * v.x;
		turns.push(if cross > 0.05 { 1 } else if u.dot(v) < -0.9 { 2 } else { -1 });
	}
	let bare_at = [];
	for st in stretches {
		let b = false;
		for k in bare { if k >= st.first && k <= st.last { b = true; } }
		bare_at.push(b);
	}
	let out = new_path();
	let made = [];
	for i in 0..n {
		if bare_at[i] { continue; }
		let s = stretches[i];
		let at_start = trim(turns[i], d, h, gap);
		let at_end = trim(turns[i + 1], d, h, gap);
		if i > 0 && bare_at[i - 1] { at_start -= room; }
		if i + 1 < n && bare_at[i + 1] { at_end -= room; }
		let run = ();
		if !s.arc {
			let u = (s.b - s.a).normalized();
			let nrm = vec2(-u.y, u.x);
			let a = s.a + nrm * d - u * at_start;
			let b = s.b + nrm * d + u * at_end;
			let len = (b - a).dot(u);
			if len >= least { run = #{ path: new_line(a, b), start: a, end: b, length: len }; }
		} else {
			let up = s.t1 > s.t0;
			let r = if up { s.r - d } else { s.r + d };
			let sign = if up { 1.0 } else { -1.0 };
			let t0 = s.t0 - sign * at_start / r;
			let t1 = s.t1 + sign * at_end / r;
			let len = (t1 - t0) * sign * r;
			if len >= least {
				let k = max(2, (len / 4.0).ceiling().to_int());
				let pts = [];
				for j in 0..=k {
					let t = t0 + (t1 - t0) * j / k;
					pts.push(s.c + vec2(t.cos(), t.sin()) * r);
				}
				run = #{ path: new_polyline(pts), start: pts[0], end: pts[k], length: len };
			}
		}
		if type_of(run) != "()" {
			run.first = s.first;
			run.last = s.last;
			out.append(run.path);
			made.push(run);
		}
	}
	#{ path: out, runs: made }
}

// How far to move a run's end along it, at a turn t (as runs classes
// them): back from a corner it runs into, on past one it goes round, then
// clear of the glyphs.
fn trim(t, d, h, gap) {
	if t == 1 { -(d + gap) } else if t == -1 { d - h * 0.6 - gap } else if t == 2 { -gap } else { 0.0 }
}

// ---- the walls ----

// The walls as shapes, each `thick` across and run on past its ends by
// half that so they meet at the corners: every closed side once (and the
// outside ones), gates left open. As one path, unioned.
fn walls(m, thick) {
	let shapes = new_path();
	let half = thick / 2.0;
	for c in 0..m.cells.len() {
		let cell = m.cells[c];
		if cell.out { continue; }
		for s in 0..cell.sides.len() {
			let side = cell.sides[s];
			if m.open[c][s] { continue; }
			if side.to >= 0 && side.to < c { continue; }
			shapes.append(wall_shape(side, half));
		}
	}
	shapes.union(new_path(), #{ fill_rule: "nonzero" })
}

// One side's wall, a band `half` either side of it, wound clockwise (so
// that walls joined nonzero don't cancel where they overlap).
fn wall_shape(side, half) {
	let pts = [];
	if !side.arc {
		let u = (side.b - side.a).normalized();
		let n = vec2(-u.y, u.x);
		let a = side.a - u * half;
		let b = side.b + u * half;
		pts = [a + n * half, b + n * half, b - n * half, a - n * half];
	} else {
		let lo = min(side.t0, side.t1) - half / side.r;
		let hi = max(side.t0, side.t1) + half / side.r;
		let k = max(2, ((hi - lo) * side.r / 4.0).ceiling().to_int());
		for j in 0..=k { let t = lo + (hi - lo) * j / k; pts.push(side.c + vec2(t.cos(), t.sin()) * (side.r + half)); }
		for j in 0..=k { let t = hi - (hi - lo) * j / k; pts.push(side.c + vec2(t.cos(), t.sin()) * (side.r - half)); }
	}
	let area = 0.0;
	for i in 0..pts.len() {
		let p = pts[i];
		let q = pts[(i + 1) % pts.len()];
		area += p.x * q.y - q.x * p.y;
	}
	if area < 0.0 { pts.reverse(); }
	new_polyline(pts, #{ closed: true })
}

// The middle of side s of cell c, and the way into the cell from it.
fn side_middle(m, c, s) {
	let side = m.cells[c].sides[s];
	if !side.arc {
		let u = (side.b - side.a).normalized();
		return #{ at: (side.a + side.b) / 2.0, inward: vec2(-u.y, u.x) };
	}
	let t = (side.t0 + side.t1) / 2.0;
	let at = side.c + vec2(t.cos(), t.sin()) * side.r;
	let out = vec2(t.cos(), t.sin());
	#{ at: at, inward: if side.t1 > side.t0 { -out } else { out } }
}
