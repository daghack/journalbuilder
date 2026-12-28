use parry2d::math::{Vec2, Rot2};
use std::ops::Add;
use std::cell::Cell;
use rand::{Rng, RngCore, SeedableRng};
use rand::rngs::StdRng;

fn rotate_around_point(point: Vec2, angle: f32) -> Vec2 {
    let rot = Rot2::new(angle);
    rot * point
}

#[derive(Debug, Clone, Copy)]
pub enum PathCmd {
    MoveTo(f32, f32),
    LineTo(f32, f32),
    CubicCurveTo(f32, f32, f32, f32, f32, f32),
    QuadraticCurveTo(f32, f32, f32, f32),
    ClosePath,
}

impl PathCmd {
    pub fn ending_point(&self) -> Option<Vec2> {
        match self {
            PathCmd::MoveTo(x, y) => Some(Vec2::new(*x, *y)),
            PathCmd::LineTo(x, y) => Some(Vec2::new(*x, *y)),
            PathCmd::CubicCurveTo(_, _, _, _, x, y) => Some(Vec2::new(*x, *y)),
            PathCmd::QuadraticCurveTo(_, _, x, y) => Some(Vec2::new(*x, *y)),
            PathCmd::ClosePath => None,
        }
    }
    pub fn interpolate(&self, first: Vec2, current: Vec2, t: f32) -> Option<Vec2> {
        match self {
            PathCmd::LineTo(x, y) => {
                let p0 = current;
                let p1 = Vec2::new(*x, *y);
                Some(l_interp(p0, p1, t))
            }
            PathCmd::CubicCurveTo(x1, y1, x2, y2, x, y) => {
                let p0 = current;
                let p1 = Vec2::new(*x1, *y1);
                let p2 = Vec2::new(*x2, *y2);
                let p3 = Vec2::new(*x, *y);
                Some(bc_interp(p0, p1, p2, p3, t))
            }
            PathCmd::QuadraticCurveTo(x1, y1, x, y) => {
                let p0 = current;
                let p1 = Vec2::new(*x1, *y1);
                let p2 = Vec2::new(*x, *y);
                Some(bq_interp(p0, p1, p2, t))
            }
            PathCmd::ClosePath => {
                let p0 = current;
                let p1 = first;
                Some(l_interp(p0, p1, t))
            }
            _ => None
        }
    }
    /// How far along it, between its ends, it turns back along x or y,
    /// drawn from `current`.
    fn turns(&self, current: Vec2) -> impl Iterator<Item = f32> {
        // How fast it goes along each axis, at t, is a t^2 + b t + c.
        let (a, b, c) = match *self {
            PathCmd::CubicCurveTo(x1, y1, x2, y2, x, y) => {
                let (p1, p2, p3) = (Vec2::new(x1, y1), Vec2::new(x2, y2), Vec2::new(x, y));
                (p3 - current + 3.0 * (p1 - p2), 2.0 * (current - 2.0 * p1 + p2), p1 - current)
            }
            PathCmd::QuadraticCurveTo(x1, y1, x, y) => {
                let (p1, p2) = (Vec2::new(x1, y1), Vec2::new(x, y));
                (Vec2::ZERO, current - 2.0 * p1 + p2, p1 - current)
            }
            _ => (Vec2::ZERO, Vec2::ZERO, Vec2::ZERO),
        };
        [(a.x, b.x, c.x), (a.y, b.y, c.y)].into_iter().flat_map(|(a, b, c)| {
            // Where that's 0. A root it hasn't got comes out infinite or not
            // a number, and is dropped with those beyond the ends.
            let q = -0.5 * (b + b.signum() * (b * b - 4.0 * a * c).sqrt());
            [q / a, c / q]
        }).filter(|t| *t > 0.0 && *t < 1.0)
    }
    pub fn points_within(&self) -> Vec<Vec2> {
        match self {
            PathCmd::MoveTo(x, y) => vec![Vec2::new(*x, *y)],
            PathCmd::LineTo(x, y) => vec![Vec2::new(*x, *y)],
            PathCmd::CubicCurveTo(x1, y1, x2, y2, x, y) => vec![Vec2::new(*x1, *y1), Vec2::new(*x2, *y2), Vec2::new(*x, *y)],
            PathCmd::QuadraticCurveTo(x1, y1, x, y) => vec![Vec2::new(*x1, *y1), Vec2::new(*x, *y)],
            PathCmd::ClosePath => vec![],
        }
    }
    /// Nudge the end point and control points by random offsets of up to
    /// `max_magnitude`.
    pub fn pos_roughen_by(&self, max_magnitude: f32, rng: &mut dyn RngCore) -> Self {
        let mut new_roughen = || {
            let random_theta = rng.random::<f32>() * std::f32::consts::PI * 2.0;
            let random_magnitude = rng.random::<f32>() * max_magnitude;
            Vec2::new(random_magnitude * random_theta.cos(), random_magnitude * random_theta.sin())
        };
        let pos_roughen = new_roughen();
        match self {
            PathCmd::MoveTo(x, y) => {
                PathCmd::MoveTo(x + pos_roughen.x, y + pos_roughen.y)
            }
            PathCmd::LineTo(x, y) => {
                PathCmd::LineTo(x + pos_roughen.x, y + pos_roughen.y)
            }
            PathCmd::CubicCurveTo(x1, y1, x2, y2, x, y) => {
                let (c1, c2) = (new_roughen(), new_roughen());
                PathCmd::CubicCurveTo(x1 + c1.x, y1 + c1.y,
                                      x2 + c2.x, y2 + c2.y,
                                      x + pos_roughen.x, y + pos_roughen.y)
            }
            PathCmd::QuadraticCurveTo(x1, y1, x, y) => {
                let control_roughen = new_roughen();
                PathCmd::QuadraticCurveTo(x1 + control_roughen.x, y1 + control_roughen.y,
                                          x + pos_roughen.x, y + pos_roughen.y)
            }
            PathCmd::ClosePath => PathCmd::ClosePath,
        }
    }
    /// The command with each of its points (control points, then the end)
    /// moved by `f`, which is given the point's index among them.
    fn map_points(&self, mut f: impl FnMut(usize, Vec2) -> Vec2) -> Self {
        let p = Vec2::new;
        match *self {
            PathCmd::MoveTo(x, y) => {
                let a = f(0, p(x, y));
                PathCmd::MoveTo(a.x, a.y)
            }
            PathCmd::LineTo(x, y) => {
                let a = f(0, p(x, y));
                PathCmd::LineTo(a.x, a.y)
            }
            PathCmd::CubicCurveTo(x1, y1, x2, y2, x, y) => {
                let (a, b, c) = (f(0, p(x1, y1)), f(1, p(x2, y2)), f(2, p(x, y)));
                PathCmd::CubicCurveTo(a.x, a.y, b.x, b.y, c.x, c.y)
            }
            PathCmd::QuadraticCurveTo(x1, y1, x, y) => {
                let (a, b) = (f(0, p(x1, y1)), f(1, p(x, y)));
                PathCmd::QuadraticCurveTo(a.x, a.y, b.x, b.y)
            }
            PathCmd::ClosePath => PathCmd::ClosePath,
        }
    }
    pub fn translate_by(&self, v: Vec2) -> Self {
        match self {
            PathCmd::MoveTo(x, y) => PathCmd::MoveTo(x + v.x, y + v.y),
            PathCmd::LineTo(x, y) => PathCmd::LineTo(x + v.x, y + v.y),
            PathCmd::CubicCurveTo(x1, y1, x2, y2, x, y) => PathCmd::CubicCurveTo(x1 + v.x, y1 + v.y, x2 + v.x, y2 + v.y, x + v.x, y + v.y),
            PathCmd::QuadraticCurveTo(x1, y1, x, y) => PathCmd::QuadraticCurveTo(x1 + v.x, y1 + v.y, x + v.x, y + v.y),
            PathCmd::ClosePath => PathCmd::ClosePath,
        }
    }
    /// Scaled about the origin, by `s.x` across and `s.y` down.
    pub fn scale_by(&self, s: Vec2) -> Self {
        match self {
            PathCmd::MoveTo(x, y) => PathCmd::MoveTo(x * s.x, y * s.y),
            PathCmd::LineTo(x, y) => PathCmd::LineTo(x * s.x, y * s.y),
            PathCmd::CubicCurveTo(x1, y1, x2, y2, x, y) => PathCmd::CubicCurveTo(x1 * s.x, y1 * s.y, x2 * s.x, y2 * s.y, x * s.x, y * s.y),
            PathCmd::QuadraticCurveTo(x1, y1, x, y) => PathCmd::QuadraticCurveTo(x1 * s.x, y1 * s.y, x * s.x, y * s.y),
            PathCmd::ClosePath => PathCmd::ClosePath,
        }
    }
    pub fn rotate_around(&self, point: Vec2, angle: f32) -> Self {
        // angle is expressed in radians from the y-axis, with positive angles being clockwise
        match self {
            PathCmd::MoveTo(x, y) => {
                let rotated_point = rotate_around_point(Vec2::new(*x, *y) - point, angle);
                PathCmd::MoveTo(rotated_point.x + point.x, rotated_point.y + point.y)
            }
            PathCmd::LineTo(x, y) => {
                let rotated_point = rotate_around_point(Vec2::new(*x, *y) - point, angle);
                PathCmd::LineTo(rotated_point.x + point.x, rotated_point.y + point.y)
            }
            PathCmd::CubicCurveTo(x1, y1, x2, y2, x, y) => {
                let rotated_point1 = rotate_around_point(Vec2::new(*x1, *y1) - point, angle);
                let rotated_point2 = rotate_around_point(Vec2::new(*x2, *y2) - point, angle);
                let rotated_point3 = rotate_around_point(Vec2::new(*x, *y) - point, angle);
                PathCmd::CubicCurveTo(rotated_point1.x + point.x, rotated_point1.y + point.y,
                                      rotated_point2.x + point.x, rotated_point2.y + point.y,
                                      rotated_point3.x + point.x, rotated_point3.y + point.y)
            }
            PathCmd::QuadraticCurveTo(x1, y1, x, y) => {
                let rotated_point1 = rotate_around_point(Vec2::new(*x1, *y1) - point, angle);
                let rotated_point2 = rotate_around_point(Vec2::new(*x, *y) - point, angle);
                PathCmd::QuadraticCurveTo(rotated_point1.x + point.x, rotated_point1.y + point.y,
                                          rotated_point2.x + point.x, rotated_point2.y + point.y)
            }
            PathCmd::ClosePath => PathCmd::ClosePath,
        }
    }
}

#[derive(Debug, Clone)]
pub struct StrokePath {
    commands: Vec<PathCmd>,
}

impl StrokePath {
    /// A path of these commands.
    pub fn from_commands(commands: Vec<PathCmd>) -> Self {
        StrokePath { commands }
    }
    /// Its commands, in order.
    pub fn commands(&self) -> &[PathCmd] {
        &self.commands
    }
    /// Each subpath as a path of its own, in order: a new one at every
    /// move. Moves that draw nothing before the next are left out.
    pub fn subpaths(&self) -> Vec<StrokePath> {
        let mut paths: Vec<Vec<PathCmd>> = Vec::new();
        for cmd in &self.commands {
            if matches!(cmd, PathCmd::MoveTo(..)) || paths.is_empty() {
                paths.push(Vec::new());
            }
            paths.last_mut().expect("just pushed").push(cmd.clone());
        }
        paths.into_iter()
            .filter(|cmds| cmds.iter().any(|c| !matches!(c, PathCmd::MoveTo(..))))
            .map(StrokePath::from_commands)
            .collect()
    }
    pub fn points_within(&self) -> Vec<Vec2> {
        let mut points = Vec::with_capacity(self.commands.len());
        self.for_each_point(|p| points.push(p));
        points
    }
    /// `f` of each of `points_within`, in order.
    pub fn for_each_point(&self, mut f: impl FnMut(Vec2)) {
        let mut point = |x: f32, y: f32| f(Vec2::new(x, y));
        for cmd in &self.commands {
            match *cmd {
                PathCmd::MoveTo(x, y) | PathCmd::LineTo(x, y) => point(x, y),
                PathCmd::CubicCurveTo(x1, y1, x2, y2, x, y) => {
                    point(x1, y1);
                    point(x2, y2);
                    point(x, y);
                }
                PathCmd::QuadraticCurveTo(x1, y1, x, y) => {
                    point(x1, y1);
                    point(x, y);
                }
                PathCmd::ClosePath => {}
            }
        }
    }
    /// A hash of the path's points, the same every run (FNV-1a over their
    /// bits).
    pub fn points_hash(&self) -> u64 {
        self.points_within().iter().flat_map(|p| [p.x.to_bits(), p.y.to_bits()])
            .fold(0xcbf29ce484222325, |hash, bits| (hash ^ bits as u64).wrapping_mul(0x100000001b3))
    }
    /// Scaled about the origin by `s` both ways.
    pub fn scaled_by(mut self, s: f32) -> Self {
        self.scale_by(Vec2::splat(s));
        self
    }
    /// Scale about the origin, by `s.x` across and `s.y` down.
    pub fn scale_by(&mut self, s: Vec2) {
        for cmd in &mut self.commands {
            *cmd = cmd.scale_by(s);
        }
    }
    pub fn translated_by(mut self, v: Vec2) -> Self {
        for cmd in &mut self.commands {
            *cmd = cmd.translate_by(v);
        }
        self
    }
    pub fn translate_by(&mut self, v: Vec2) {
        for cmd in &mut self.commands {
            *cmd = cmd.translate_by(v);
        }
    }
    pub fn rotated_around(mut self, point: Vec2, angle: f32) -> Self {
        for cmd in &mut self.commands {
            *cmd = cmd.rotate_around(point, angle);
        }
        self
    }
    pub fn rotate_around(&mut self, point: Vec2, angle: f32) {
        for cmd in &mut self.commands {
            *cmd = cmd.rotate_around(point, angle);
        }
    }
    /// The path leant over as italics lean: each point moved across by
    /// `shear` times its height above the origin (y is down, so a positive
    /// shear leans tops right and bottoms left).
    pub fn sheared_by(mut self, shear: f32) -> Self {
        for cmd in &mut self.commands {
            *cmd = cmd.map_points(|_, p| Vec2::new(p.x - shear * p.y, p.y));
        }
        self
    }
    /// The same path with every line and quadratic segment written as a
    /// cubic, which the SVG output's roughening works on.
    pub fn to_cubics(&self) -> StrokePath {
        let mut current = Vec2::ZERO;
        let mut subpath_start = Vec2::ZERO;
        let commands = self.commands.iter().map(|cmd| {
            let cubic = match *cmd {
                PathCmd::MoveTo(x, y) => {
                    subpath_start = Vec2::new(x, y);
                    PathCmd::MoveTo(x, y)
                }
                // Control points on the end point keep it straight.
                PathCmd::LineTo(x, y) => PathCmd::CubicCurveTo(x, y, x, y, x, y),
                PathCmd::CubicCurveTo(..) => *cmd,
                PathCmd::QuadraticCurveTo(qx, qy, x, y) => {
                    // The exact cubic: each control point is 2/3 of the way
                    // from an end point to the quadratic's control point.
                    let (q, end) = (Vec2::new(qx, qy), Vec2::new(x, y));
                    let c1 = current + (q - current) * (2.0 / 3.0);
                    let c2 = end + (q - end) * (2.0 / 3.0);
                    PathCmd::CubicCurveTo(c1.x, c1.y, c2.x, c2.y, x, y)
                }
                PathCmd::ClosePath => PathCmd::ClosePath,
            };
            current = cmd.ending_point().unwrap_or(subpath_start);
            cubic
        }).collect();
        StrokePath { commands }
    }
    pub fn adjust_by(&mut self, mut f: impl FnMut(&PathCmd) -> PathCmd) {
        for cmd in &mut self.commands {
            *cmd = f(cmd);
        }
    }
    /// Move every point, control points too, by `f`.
    pub fn map_points(&mut self, mut f: impl FnMut(Vec2) -> Vec2) {
        for cmd in &mut self.commands {
            *cmd = cmd.map_points(|_, p| f(p));
        }
    }
    pub fn rotated_by(self, angle: f32) -> Self {
        self.rotated_around(Vec2::new(0.0, 0.0), angle)
    }
    /// The path drawn `passes` times over, as a hand goes back over its
    /// strokes, each pass a little astray: a pass of a subpath is moved by
    /// an offset that runs along it from one random offset at its start to
    /// another at its end, each up to `jitter` long. So its ends stray
    /// independently, and a straight stroke stays straight but turns,
    /// stretches and shifts. A subpath's passes follow one another.
    pub fn retraced(&self, passes: usize, jitter: f32, rng: &mut dyn RngCore) -> StrokePath {
        let mut offset = || {
            // Uniform over the disc.
            let r = jitter * rng.random::<f32>().sqrt();
            let a = rng.random::<f32>() * std::f32::consts::TAU;
            Vec2::new(r * a.cos(), r * a.sin())
        };
        let mut commands = Vec::new();
        for substroke in self.to_substrokes() {
            let spans = substroke.spans();
            for _ in 0..passes {
                let (start, end) = (offset(), offset());
                for (cmd, &(from, to)) in substroke.commands.iter().zip(&spans) {
                    // A command's points are spaced evenly over its span.
                    let n = cmd.points_within().len().max(1) as f32;
                    commands.push(cmd.map_points(|k, p| {
                        let t = from + (to - from) * (k + 1) as f32 / n;
                        p + start + (end - start) * t
                    }));
                }
            }
        }
        StrokePath { commands }
    }
    /// The path with every point, control points included, moved by its
    /// own random offset of up to `jitter`, so curves change shape as well
    /// as place. Subpaths stay joined: a command starts where the last one
    /// ends, wherever that has moved to.
    pub fn point_jittered(&self, jitter: f32, rng: &mut dyn RngCore) -> StrokePath {
        let commands = self.commands.iter().map(|cmd| cmd.map_points(|_, p| {
            // Uniform over the disc.
            let r = jitter * rng.random::<f32>().sqrt();
            let a = rng.random::<f32>() * std::f32::consts::TAU;
            p + Vec2::new(r * a.cos(), r * a.sin())
        })).collect();
        StrokePath { commands }
    }
    /// The path bent by smooth noise, as a hand's slow tremor bends it:
    /// each point moved by an offset of up to `amount` across and down,
    /// which wanders as it goes along its subpath, turning about every
    /// `length` units, each subpath its own way (drawn from `rng`). Long
    /// segments are cut into pieces a quarter of `length` long first, so
    /// they bend too; every segment becomes a cubic. Subpaths stay joined,
    /// and a closed one is closed by a short straight line.
    pub fn warped(&self, amount: f32, length: f32, rng: &mut dyn RngCore) -> StrokePath {
        use noise::{NoiseFn, Perlin};
        let noise = Perlin::new(rng.next_u32());
        let length = length.max(1e-3);
        let piece = length / 4.0;
        // Where a subpath reads the noise from: its own stretch of it.
        let mut lane = || (rng.random::<f64>() * 1000.0, rng.random::<f64>() * 1000.0);
        let offset = |(a, b): (f64, f64), along: f32| {
            let x = (along / length) as f64;
            // Two octaves, as pressure wanders, rarely past ±0.9 together.
            let n = |a: f64, b: f64| {
                let v = noise.get([x + a, b]) + 0.5 * noise.get([2.0 * x + a + 17.31, b + 5.13]);
                (v as f32 / 0.9).clamp(-1.0, 1.0)
            };
            Vec2::new(n(a, b), n(b + 31.7, a + 3.37)) * amount
        };
        let mut commands = Vec::with_capacity(self.commands.len() * 2);
        let (mut current, mut start) = (Vec2::ZERO, Vec2::ZERO);
        let mut here: Option<(f64, f64)> = None;
        let mut along = 0.0f32;
        // A cubic from `current`, cut into pieces, each piece's points moved
        // by the offset where they are along the subpath.
        let bend = |commands: &mut Vec<PathCmd>, lane: (f64, f64), along: &mut f32, p: [Vec2; 4]| {
            let polygon = p[0].distance(p[1]) + p[1].distance(p[2]) + p[2].distance(p[3]);
            let reach = (polygon + p[0].distance(p[3])) / 2.0;
            let pieces = ((reach / piece).ceil() as usize).clamp(1, 1000);
            let mut rest = p;
            for k in 0..pieces {
                let (q, after) = split_cubic(rest, 1.0 / (pieces - k) as f32);
                rest = after;
                let (s0, step) = (*along + reach * k as f32 / pieces as f32, reach / pieces as f32);
                let (c1, c2, end) = (q[1] + offset(lane, s0 + step / 3.0), q[2] + offset(lane, s0 + step * 2.0 / 3.0), q[3] + offset(lane, s0 + step));
                commands.push(PathCmd::CubicCurveTo(c1.x, c1.y, c2.x, c2.y, end.x, end.y));
            }
            *along += reach;
        };
        for cmd in &self.commands {
            let third = |a: Vec2, b: Vec2| [a, a + (b - a) / 3.0, a + (b - a) * (2.0 / 3.0), b];
            match *cmd {
                PathCmd::MoveTo(x, y) => {
                    (current, start, along) = (Vec2::new(x, y), Vec2::new(x, y), 0.0);
                    let lane = *here.insert(lane());
                    let p = current + offset(lane, 0.0);
                    commands.push(PathCmd::MoveTo(p.x, p.y));
                }
                PathCmd::ClosePath => {
                    let lane = *here.get_or_insert_with(&mut lane);
                    if current.distance(start) > 1e-4 {
                        bend(&mut commands, lane, &mut along, third(current, start));
                    }
                    commands.push(PathCmd::ClosePath);
                    current = start;
                }
                _ => {
                    // Drawn from the origin before any move.
                    let lane = match here {
                        Some(lane) => lane,
                        None => {
                            let lane = *here.insert(lane());
                            let p = offset(lane, 0.0);
                            commands.push(PathCmd::MoveTo(p.x, p.y));
                            lane
                        }
                    };
                    let end = cmd.ending_point().expect("a segment ends somewhere");
                    let p = match *cmd {
                        PathCmd::CubicCurveTo(x1, y1, x2, y2, ..) => [current, Vec2::new(x1, y1), Vec2::new(x2, y2), end],
                        PathCmd::QuadraticCurveTo(qx, qy, ..) => {
                            let q = Vec2::new(qx, qy);
                            [current, current + (q - current) * (2.0 / 3.0), end + (q - end) * (2.0 / 3.0), end]
                        }
                        _ => third(current, end),
                    };
                    bend(&mut commands, lane, &mut along, p);
                    current = end;
                }
            }
        }
        StrokePath { commands }
    }
    /// How long its subpaths are, all together, closing lines included.
    pub fn length(&self) -> f32 {
        self.flattened(0.1).iter().map(|(points, closed)| {
            let open: f32 = points.windows(2).map(|w| w[0].distance(w[1])).sum();
            let close = match (closed, points.first(), points.last()) {
                (true, Some(a), Some(b)) => a.distance(*b),
                _ => 0.0,
            };
            open + close
        }).sum()
    }
    /// The box its lines reach the sides of, its least corner and its
    /// greatest: exact at any size, unlike a flattened path's. None if it
    /// has no points.
    pub fn bounds(&self) -> Option<(Vec2, Vec2)> {
        let (mut min, mut max) = (Vec2::splat(f32::INFINITY), Vec2::splat(f32::NEG_INFINITY));
        let (mut current, mut start) = (Vec2::ZERO, Vec2::ZERO);
        for cmd in &self.commands {
            if let PathCmd::MoveTo(x, y) = *cmd {
                start = Vec2::new(x, y);
                current = start;
            }
            let end = cmd.ending_point().unwrap_or(start);
            let turns = cmd.turns(current).filter_map(|t| cmd.interpolate(start, current, t));
            for p in turns.chain([current, end]) {
                min = min.min(p);
                max = max.max(p);
            }
            current = end;
        }
        (min.x <= max.x).then_some((min, max))
    }
    /// How many subpaths `to_substrokes` makes of it.
    pub fn substroke_count(&self) -> usize {
        let moves = self.commands.iter().filter(|cmd| matches!(cmd, PathCmd::MoveTo(..))).count();
        // Commands before the first move are a subpath too.
        moves + usize::from(self.commands.first().is_some_and(|cmd| !matches!(cmd, PathCmd::MoveTo(..))))
    }
    pub fn to_substrokes(&self) -> Vec<SubstrokePath> {
        let mut substrokes = Vec::new();
        let mut current_substroke = SubstrokePath::new(Vec::new());
        for cmd in &self.commands {
            if let PathCmd::MoveTo(_, _) = cmd
                && !current_substroke.commands.is_empty() {
                    substrokes.push(SubstrokePath::new(std::mem::take(&mut current_substroke.commands)));
                }
            current_substroke.commands.push(*cmd);
        }
        if !current_substroke.commands.is_empty() {
            substrokes.push(current_substroke);
        }
        substrokes
    }
    pub fn new() -> Self {
        StrokePath {
            commands: Vec::new(),
        }
    }
    pub fn circle(center: Vec2, radius: f32) -> Self {
        let mut path = StrokePath::new();
        let kappa = 0.552_284_8; // Approximation constant
        path = path.move_to(center.x + radius, center.y);
        path = path.cubic_curve_to(
            center.x + radius, center.y + kappa * radius,
            center.x + kappa * radius, center.y + radius,
            center.x, center.y + radius,
        );
        path = path.cubic_curve_to(
            center.x - kappa * radius, center.y + radius,
            center.x - radius, center.y + kappa * radius,
            center.x - radius, center.y,
        );
        path = path.cubic_curve_to(
            center.x - radius, center.y - kappa * radius,
            center.x - kappa * radius, center.y - radius,
            center.x, center.y - radius,
        );
        path = path.cubic_curve_to(
            center.x + kappa * radius, center.y - radius,
            center.x + radius, center.y - kappa * radius,
            center.x + radius, center.y,
        );
        // over draw to get a cleaner join
        let theta_overdraw_rad = std::f32::consts::PI / 32.0;
        let resolution = 32;
        for i in 1..(resolution + 1) {
            let next_theta = ((i as f32) / (resolution as f32)) * std::f32::consts::TAU + theta_overdraw_rad;
            let next_point = Vec2::new(
                center.x + radius * next_theta.cos(),
                center.y + radius * next_theta.sin(),
            );
            path = path.line_to(next_point.x, next_point.y);
        }
        path = path.close_path();
        path
    }
    pub fn rectangle(center: Vec2, width: f32, height: f32) -> Self {
        let half_w = width / 2.0;
        let half_h = height / 2.0;
        let mut path = StrokePath::new();
        path = path.move_to(center.x - half_w, center.y - half_h);
        path = path.line_to(center.x + half_w, center.y - half_h);
        path = path.line_to(center.x + half_w, center.y + half_h);
        path = path.line_to(center.x - half_w, center.y + half_h);
        path = path.close_path();
        path
    }
    /// A circular arc from `start_rad` to `end_rad` (either direction),
    /// built from cubic segments of at most 90 degrees each.
    pub fn arc(center: Vec2, radius: f32, start_rad: f32, end_rad: f32) -> Self {
        let sweep = end_rad - start_rad;
        let segments = ((sweep.abs() / std::f32::consts::FRAC_PI_2).ceil() as usize).max(1);
        let step = sweep / segments as f32;
        // Control-point distance for a cubic approximating a circular arc.
        let k = 4.0 / 3.0 * (step / 4.0).tan() * radius;
        let point = |a: f32| center + Vec2::new(a.cos(), a.sin()) * radius;
        let tangent = |a: f32| Vec2::new(-a.sin(), a.cos()) * k;
        let start = point(start_rad);
        let mut path = StrokePath::new().move_to(start.x, start.y);
        for i in 0..segments {
            let a0 = start_rad + step * i as f32;
            let a1 = a0 + step;
            let (p0, p3) = (point(a0), point(a1));
            let c1 = p0 + tangent(a0);
            let c2 = p3 - tangent(a1);
            path = path.cubic_curve_to(c1.x, c1.y, c2.x, c2.y, p3.x, p3.y);
        }
        path
    }
    pub fn line(start: Vec2, end: Vec2) -> Self {
        let mut path = StrokePath::new();
        path = path.move_to(start.x, start.y);
        path = path.line_to(end.x, end.y);
        path
    }
    pub fn move_to(mut self, x: f32, y: f32) -> Self {
        self.commands.push(PathCmd::MoveTo(x, y));
        self
    }
    pub fn line_to(mut self, x: f32, y: f32) -> Self {
        self.commands.push(PathCmd::LineTo(x, y));
        self
    }
    pub fn cubic_curve_to(mut self, x1: f32, y1: f32, x2: f32, y2: f32, x: f32, y: f32) -> Self {
        self.commands.push(PathCmd::CubicCurveTo(x1, y1, x2, y2, x, y));
        self
    }
    pub fn quadratic_curve_to(mut self, x1: f32, y1: f32, x: f32, y: f32) -> Self {
        self.commands.push(PathCmd::QuadraticCurveTo(x1, y1, x, y));
        self
    }
    pub fn close_path(mut self) -> Self {
        self.commands.push(PathCmd::ClosePath);
        self
    }
    pub fn append(&mut self, other: StrokePath) {
        self.commands.extend(other.commands);
    }
    pub fn get_hull_points(&self) -> Vec<Vec2> {
        let substrokes = &self.to_substrokes();
        // The jitter keeps the hull from degenerating on straight runs; a
        // fixed seed keeps hulls, and so symbol placement, the same every run.
        let mut rng = StdRng::seed_from_u64(0);
        let rand_offset_amount = 0.01;
        let mut points = Vec::new();
        for substroke in substrokes {
            for sample in substroke.get_point_samples(0.01) {
                let rand_offset = rng.random::<f32>() * rand_offset_amount - (rand_offset_amount / 2.0);
                points.push(sample.point + Vec2::new(rand_offset, rand_offset));
            }
        }
        points
    }
    pub fn sample_points_along(&self, step: f32) -> Vec<CurveSample> {
        let substrokes = self.to_substrokes();
        let mut samples = Vec::new();
        for substroke in substrokes {
            samples.extend(substroke.get_point_samples(step));
        }
        samples
    }
    pub fn merge_path(mut self, other: &StrokePath) -> Self {
        self.commands.extend(other.commands.clone());
        self
    }
    /// Each subpath as points at most `step` apart, keeping every
    /// command's end point (so corners and the points subpaths start from
    /// are among them); curves are flattened.
    pub fn polylines(&self, step: f32) -> Vec<Vec<Vec2>> {
        let mut lines: Vec<Vec<Vec2>> = Vec::new();
        let (mut current, mut start) = (Vec2::ZERO, Vec2::ZERO);
        for cmd in &self.commands {
            if let PathCmd::MoveTo(x, y) = *cmd {
                current = Vec2::new(x, y);
                start = current;
                lines.push(vec![current]);
                continue;
            }
            if lines.is_empty() {
                lines.push(vec![current]);
            }
            // Enough pieces that none is longer than `step`, judged by the
            // control polygon, which is never shorter than the curve.
            let reach = cmd.points_within().iter().fold((current, 0.0), |(at, sum), &p| (p, sum + at.distance(p))).1
                .max(current.distance(start));
            let pieces = ((reach / step).ceil() as usize).clamp(1, 10_000);
            let line = lines.last_mut().expect("a subpath was started");
            for k in 1..=pieces {
                if let Some(p) = cmd.interpolate(start, current, k as f32 / pieces as f32) {
                    line.push(p);
                }
            }
            current = cmd.ending_point().unwrap_or(start);
        }
        lines.retain(|line| line.len() > 1);
        lines
    }
    /// Each subpath as a polyline within `tolerance` of its curves, and
    /// whether it was closed (its last point then joins its first).
    /// Straight segments stay one piece however long they are; a subpath
    /// that's a single point gives one point.
    pub fn flattened(&self, tolerance: f32) -> Vec<(Vec<Vec2>, bool)> {
        let mut lines: Vec<(Vec<Vec2>, bool)> = Vec::new();
        let (mut current, mut start) = (Vec2::ZERO, Vec2::ZERO);
        for cmd in &self.commands {
            if let PathCmd::MoveTo(x, y) = *cmd {
                current = Vec2::new(x, y);
                start = current;
                lines.push((vec![current], false));
                continue;
            }
            // Drawing on after a close starts a new subpath at the start.
            if lines.last().is_none_or(|line| line.1) {
                lines.push((vec![current], false));
            }
            // Pieces enough that a chord strays at most `tolerance` from the
            // curve: a curve's distance from its chords is at most an eighth
            // of its largest second derivative over pieces squared.
            let second = |p0: Vec2, p1: Vec2, p2: Vec2| (p0 - 2.0 * p1 + p2).length();
            let bend = match *cmd {
                PathCmd::CubicCurveTo(x1, y1, x2, y2, x, y) => {
                    let (c1, c2, end) = (Vec2::new(x1, y1), Vec2::new(x2, y2), Vec2::new(x, y));
                    6.0 * second(current, c1, c2).max(second(c1, c2, end))
                }
                PathCmd::QuadraticCurveTo(x1, y1, x, y) => 2.0 * second(current, Vec2::new(x1, y1), Vec2::new(x, y)),
                _ => 0.0,
            };
            let pieces = if bend > 0.0 {
                ((bend / (8.0 * tolerance.max(1e-4))).sqrt().ceil() as usize).clamp(1, 1000)
            } else {
                1
            };
            let line = lines.last_mut().expect("a subpath was started");
            for k in 1..=pieces {
                if let Some(p) = cmd.interpolate(start, current, k as f32 / pieces as f32) {
                    line.0.push(p);
                }
            }
            if let PathCmd::ClosePath = cmd {
                line.1 = true;
                line.0.pop(); // the start again
            }
            current = cmd.ending_point().unwrap_or(start);
        }
        lines
    }
}

impl Default for StrokePath {
    fn default() -> Self {
        Self::new()
    }
}

/// Parses SVG path data: every command except arcs, absolute or relative,
/// with numbers separated by whitespace, commas, or nothing where that's
/// unambiguous (`1-2`, `.5.5`), and repeated argument groups after a
/// command (extra pairs after a moveto are linetos).
impl std::str::FromStr for StrokePath {
    type Err = String;
    fn from_str(data: &str) -> Result<Self, String> {
        PathParser { data: data.as_bytes(), pos: 0 }.parse()
    }
}

struct PathParser<'a> {
    data: &'a [u8],
    pos: usize,
}

impl PathParser<'_> {
    fn skip_separators(&mut self) {
        while self.pos < self.data.len() && (self.data[self.pos].is_ascii_whitespace() || self.data[self.pos] == b',') {
            self.pos += 1;
        }
    }

    fn peek(&mut self) -> Option<u8> {
        self.skip_separators();
        self.data.get(self.pos).copied()
    }

    fn digits(&mut self) -> usize {
        let start = self.pos;
        while self.pos < self.data.len() && self.data[self.pos].is_ascii_digit() {
            self.pos += 1;
        }
        self.pos - start
    }

    fn number(&mut self, cmd: u8) -> Result<f32, String> {
        self.skip_separators();
        let start = self.pos;
        if matches!(self.data.get(self.pos), Some(b'+' | b'-')) {
            self.pos += 1;
        }
        let mut digits = self.digits();
        if self.data.get(self.pos) == Some(&b'.') {
            self.pos += 1;
            digits += self.digits();
        }
        if digits == 0 {
            self.pos = start;
            return Err(format!("'{}' expects more numbers at byte {}", cmd as char, start));
        }
        if matches!(self.data.get(self.pos), Some(b'e' | b'E')) {
            let mantissa_end = self.pos;
            self.pos += 1;
            if matches!(self.data.get(self.pos), Some(b'+' | b'-')) {
                self.pos += 1;
            }
            if self.digits() == 0 {
                self.pos = mantissa_end;
            }
        }
        let text = std::str::from_utf8(&self.data[start..self.pos]).expect("numbers are ASCII");
        text.parse().map_err(|_| format!("invalid number '{}' at byte {}", text, start))
    }

    fn point(&mut self, cmd: u8, origin: Vec2) -> Result<Vec2, String> {
        let x = self.number(cmd)?;
        let y = self.number(cmd)?;
        Ok(origin + Vec2::new(x, y))
    }

    fn parse(mut self) -> Result<StrokePath, String> {
        let mut path = StrokePath::new();
        let mut current = Vec2::ZERO;
        let mut subpath_start = Vec2::ZERO;
        // The previous segment's last control point, for S and T to reflect.
        let mut last_cubic_control: Option<Vec2> = None;
        let mut last_quad_control: Option<Vec2> = None;
        let mut cmd: Option<u8> = None;
        while let Some(next) = self.peek() {
            if next.is_ascii_alphabetic() {
                self.pos += 1;
                if cmd.is_none() && !matches!(next, b'M' | b'm') {
                    return Err(format!("path data must start with a moveto, not '{}'", next as char));
                }
                cmd = Some(next);
                if matches!(next, b'Z' | b'z') {
                    path = path.close_path();
                    current = subpath_start;
                    last_cubic_control = None;
                    last_quad_control = None;
                    continue;
                }
            } else if !matches!(next, b'0'..=b'9' | b'.' | b'+' | b'-') {
                return Err(format!("unexpected '{}' at byte {}", next as char, self.pos));
            }
            let c = cmd.ok_or("path data must start with a moveto")?;
            let origin = if c.is_ascii_lowercase() { current } else { Vec2::ZERO };
            let (mut cubic_control, mut quad_control) = (None, None);
            match c.to_ascii_uppercase() {
                b'M' => {
                    current = self.point(c, origin)?;
                    subpath_start = current;
                    path = path.move_to(current.x, current.y);
                    // Further pairs are implicit linetos.
                    cmd = Some(if c == b'm' { b'l' } else { b'L' });
                }
                b'L' => {
                    current = self.point(c, origin)?;
                    path = path.line_to(current.x, current.y);
                }
                b'H' => {
                    current.x = origin.x + self.number(c)?;
                    path = path.line_to(current.x, current.y);
                }
                b'V' => {
                    current.y = origin.y + self.number(c)?;
                    path = path.line_to(current.x, current.y);
                }
                b'C' | b'S' => {
                    let c1 = if c.eq_ignore_ascii_case(&b'C') {
                        self.point(c, origin)?
                    } else {
                        last_cubic_control.map_or(current, |p| 2.0 * current - p)
                    };
                    let c2 = self.point(c, origin)?;
                    current = self.point(c, origin)?;
                    path = path.cubic_curve_to(c1.x, c1.y, c2.x, c2.y, current.x, current.y);
                    cubic_control = Some(c2);
                }
                b'Q' | b'T' => {
                    let control = if c.eq_ignore_ascii_case(&b'Q') {
                        self.point(c, origin)?
                    } else {
                        last_quad_control.map_or(current, |p| 2.0 * current - p)
                    };
                    current = self.point(c, origin)?;
                    path = path.quadratic_curve_to(control.x, control.y, current.x, current.y);
                    quad_control = Some(control);
                }
                b'Z' => return Err(format!("unexpected number after '{}' at byte {}", c as char, self.pos)),
                b'A' => return Err("arcs ('A'/'a') aren't supported".to_string()),
                _ => return Err(format!("unknown path command '{}'", c as char)),
            }
            last_cubic_control = cubic_control;
            last_quad_control = quad_control;
        }
        Ok(path)
    }
}

/// SVG path data, one command at a time.
/// `value` written as `{}` writes it, only faster: SVG is mostly numbers.
pub fn push_number(out: &mut Vec<u8>, value: f32) {
    let mut buffer = ryu::Buffer::new();
    if value.is_finite() {
        let text = buffer.format_finite(value);
        let text = text.strip_suffix(".0").unwrap_or(text);
        let dot = text.bytes().position(|b| b == b'.').unwrap_or(text.len() - 1);
        // Ryu writes very large and small numbers in scientific notation,
        // and rounds a number exactly between two shortest spellings to the
        // even one, neither of which `{}` does.
        if !text.as_bytes().contains(&b'e') && fraction_bits(value) != (text.len() - dot) as i32 {
            out.extend_from_slice(text.as_bytes());
            return;
        }
    }
    out.extend_from_slice(value.to_string().as_bytes());
}

/// `value` as `push_number` writes it and `trim_decimals` cuts it to two
/// places, only faster, as the web editor's SVGs are nothing but those.
pub fn push_cut_number(out: &mut Vec<u8>, value: f32) {
    // Exactly: 24 bits by 7.
    let hundredths = value.abs() as f64 * 100.0;
    let whole = hundredths.floor();
    let fraction = hundredths - whole;
    // At least half of the number's last place: however `{}` writes it,
    // it's that near. If no hundredth's that near, it's written with more
    // than two places, cut to `whole`.
    let near = hundredths * f64::from_bits((1023 - 24) << 52);
    if fraction > near && 1.0 - fraction > near {
        if value < 0.0 {
            out.push(b'-');
        }
        let whole = whole as u32;
        let mut digits = [0u8; 13];
        let mut start = digits.len() - 3;
        digits[start] = b'.';
        digits[start + 1] = b'0' + (whole / 10 % 10) as u8;
        digits[start + 2] = b'0' + (whole % 10) as u8;
        let mut left = whole / 100;
        loop {
            start -= 1;
            digits[start] = b'0' + (left % 10) as u8;
            left /= 10;
            if left == 0 {
                break;
            }
        }
        out.extend_from_slice(&digits[start..]);
    } else {
        out.extend_from_slice(trim_decimals(&value.to_string(), 2).as_bytes());
    }
}

/// `text` with every decimal number cut to at most `places` places.
pub fn trim_decimals(text: &str, places: usize) -> String {
    let bytes = text.as_bytes();
    let mut out = String::with_capacity(bytes.len());
    // What's before this has been copied or cut.
    let mut copied = 0;
    let mut i = 1;
    while i < bytes.len() {
        if bytes[i] == b'.' && bytes[i - 1].is_ascii_digit() {
            let start = i + 1;
            let mut end = start;
            while bytes.get(end).is_some_and(u8::is_ascii_digit) {
                end += 1;
            }
            out.push_str(&text[copied..(start + places).min(end)]);
            copied = end;
            i = end;
        }
        i += 1;
    }
    out.push_str(&text[copied..]);
    out
}

/// How many binary places a finite number has after its point, which is how
/// many decimal places it takes to write it exactly.
fn fraction_bits(value: f32) -> i32 {
    let bits = value.to_bits();
    let exponent = (bits >> 23 & 0xff) as i32;
    let mantissa = bits & 0x7f_ffff | if exponent > 0 { 0x80_0000 } else { 0 };
    150 - exponent.max(1) - mantissa.trailing_zeros() as i32
}

impl std::fmt::Display for PathCmd {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        match self {
            PathCmd::MoveTo(x, y) => write!(f, "M {} {}", x, y),
            PathCmd::LineTo(x, y) => write!(f, "L {} {}", x, y),
            PathCmd::CubicCurveTo(x1, y1, x2, y2, x, y) => write!(f, "C {} {} {} {} {} {}", x1, y1, x2, y2, x, y),
            PathCmd::QuadraticCurveTo(x1, y1, x, y) => write!(f, "Q {} {} {} {}", x1, y1, x, y),
            PathCmd::ClosePath => write!(f, "Z"),
        }
    }
}

/// SVG path data, with a space after each command.
impl std::fmt::Display for StrokePath {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        for cmd in &self.commands {
            write!(f, "{} ", cmd)?;
        }
        Ok(())
    }
}

impl Add for StrokePath {
    type Output = StrokePath;

    fn add(mut self, other: Self) -> Self {
        self.commands.extend(other.commands.clone());
        self
    }
}

impl From<parry2d::bounding_volume::Aabb> for StrokePath {
    fn from(aabb: parry2d::bounding_volume::Aabb) -> Self {
        let center = aabb.center();
        let width = aabb.extents().x;
        let height = aabb.extents().y;
        StrokePath::rectangle(center, width, height)
    }
}

#[derive(Debug, Clone, Copy)]
pub struct CurveSample {
    pub point: Vec2,
    pub normal: Vec2,
    pub distance: f32,
    pub t: f32,
}

pub type CurveLength = f32;
pub type PriorDistance = f32;
/// Samples curves evenly in `t`: where a curve is at each, and its normal
/// there, from where it is a step either side. Made once for all of a path's
/// curves, as they're all sampled at the same places.
struct Sampler {
    /// Each sample's `t`, but the ends', then each a step back, then each a
    /// step on.
    ts: Vec<f32>,
    /// Where the curve is at each of those.
    xs: Vec<f32>,
    ys: Vec<f32>,
    /// Which way it runs at each sample, and how far it's come since a step
    /// back.
    tangents: Vec<Vec2>,
    steps: Vec<f32>,
}

impl Sampler {
    fn new(sample_count: usize) -> Self {
        let delta_t = 1.0 / (sample_count + 2) as f32;
        let inner = |step: f32| (1..sample_count + 2).map(move |i| i as f32 * delta_t + step);
        let ts: Vec<f32> = (1..sample_count + 2).map(|i| i as f32 * delta_t).chain(inner(-delta_t)).chain(inner(delta_t)).collect();
        let n = sample_count + 1;
        Sampler { xs: vec![0.0; ts.len()], ys: vec![0.0; ts.len()], tangents: vec![Vec2::ZERO; n], steps: vec![0.0; n], ts }
    }

    /// Add the samples of `cmd` to `samples`, their distances `along` further
    /// than along the curve, and give its length.
    fn sample(&mut self, cmd: &PathCmd, start: Vec2, current: Vec2, along: f32, samples: &mut Vec<CurveSample>) -> CurveLength {
        // As `PathCmd::interpolate`, a coordinate at a time.
        let coordinate = |at: &mut [f32], ts: &[f32], c: fn(Vec2) -> f32| match *cmd {
            PathCmd::LineTo(..) | PathCmd::ClosePath => {
                let (p0, p1) = (c(current), c(cmd.ending_point().unwrap_or(start)));
                for (at, &t) in at.iter_mut().zip(ts) {
                    let u = 1.0 - t;
                    *at = u * p0 + t * p1;
                }
            }
            PathCmd::QuadraticCurveTo(x1, y1, x, y) => {
                let (p0, p1, p2) = (c(current), c(Vec2::new(x1, y1)), c(Vec2::new(x, y)));
                for (at, &t) in at.iter_mut().zip(ts) {
                    let u = 1.0 - t;
                    *at = u * u * p0 + 2.0 * u * t * p1 + t * t * p2;
                }
            }
            PathCmd::CubicCurveTo(x1, y1, x2, y2, x, y) => {
                let (p0, p1, p2, p3) = (c(current), c(Vec2::new(x1, y1)), c(Vec2::new(x2, y2)), c(Vec2::new(x, y)));
                for (at, &t) in at.iter_mut().zip(ts) {
                    let u = 1.0 - t;
                    *at = u * u * u * p0 + 3.0 * u * u * t * p1 + 3.0 * u * t * t * p2 + t * t * t * p3;
                }
            }
            PathCmd::MoveTo(..) => unreachable!("a move has no samples"),
        };
        coordinate(&mut self.xs, &self.ts, |p| p.x);
        coordinate(&mut self.ys, &self.ts, |p| p.y);
        // Several at once, as the compiler sees to it.
        let n = self.steps.len();
        let ((xs, back_xs), on_xs) = (self.xs[..2 * n].split_at(n), &self.xs[2 * n..][..n]);
        let ((ys, back_ys), on_ys) = (self.ys[..2 * n].split_at(n), &self.ys[2 * n..][..n]);
        for (k, tangent) in self.tangents.iter_mut().enumerate() {
            *tangent = (Vec2::new(on_xs[k], on_ys[k]) - Vec2::new(back_xs[k], back_ys[k])).normalize();
        }
        for (k, step) in self.steps.iter_mut().enumerate() {
            *step = Vec2::new(back_xs[k], back_ys[k]).distance(Vec2::new(xs[k], ys[k]));
        }
        let first = samples.len();
        let mut distance = 0.0;
        // The first sample takes its normal from those after it, so it's put
        // in at the end.
        samples.push(CurveSample { point: Vec2::ZERO, normal: Vec2::ZERO, distance: along, t: 0.0 });
        samples.extend((0..n).map(|k| {
            let tangent = self.tangents[k];
            let normal = if tangent.x.is_nan() || tangent.y.is_nan() {
                Vec2::new(0.0, 1.0)
            } else {
                Vec2::new(-tangent.y, tangent.x)
            };
            if self.steps[k].is_finite() {
                distance += self.steps[k];
            }
            CurveSample { point: Vec2::new(xs[k], ys[k]), normal, distance: distance + along, t: self.ts[k] }
        }));
        // add the sample for 0 and 1, extrapolating the normals from the first and second sample for 0 and the last and second to last for 1
        let curve = |t: f32| cmd.interpolate(start, current, t).expect("a curve is somewhere at every t");
        let made = &samples[first..];
        let (point, normal) = (curve(0.0), made[1].normal - (made[2].normal - made[1].normal));
        let last = made.len() - 1;
        let end = curve(1.0);
        let last_step = made[last].point.distance(end);
        // The whole curve's length, so that distances along a path reach each
        // curve's end (they used to stop a sample short of it).
        let length = distance + if last_step.is_finite() { last_step } else { 0.0 };
        let last_normal = made[last].normal + (made[last].normal - made[last - 1].normal);
        samples[first] = CurveSample { point, normal, ..samples[first] };
        samples.push(CurveSample { point: end, normal: last_normal, distance: length + along, t: 1.0 });
        length
    }
}

/// A subpath measured along its length: the point and normal at any
/// distance from its start. Curves are sampled `samples_per_curve` times and
/// interpolated between.
pub struct Walk {
    /// Every curve's samples in turn, with distances from the subpath's
    /// start. Where curves meet, both ends are kept.
    samples: Vec<CurveSample>,
    length: f32,
}

impl Walk {
    pub fn new(substroke: &SubstrokePath, samples_per_curve: usize) -> Self {
        let mut samples = Vec::with_capacity(substroke.commands.len() * (samples_per_curve + 3));
        let mut sampler = Sampler::new(samples_per_curve);
        let mut current = Vec2::ZERO;
        let mut start = None;
        let mut length = 0.0;
        for cmd in &substroke.commands {
            if let PathCmd::MoveTo(x, y) = cmd {
                current = Vec2::new(*x, *y);
                start = Some(current);
                continue;
            }
            length += sampler.sample(cmd, start.unwrap_or(current), current, length, &mut samples);
            current = cmd.ending_point().unwrap_or(current);
        }
        Walk { samples, length }
    }
    pub fn length(&self) -> f32 {
        self.length
    }
    /// The point `distance` along, or `None` past either end.
    pub fn at(&self, distance: f32) -> Option<CurveSample> {
        if !(0.0..=self.length).contains(&distance) || self.samples.len() < 2 {
            return None;
        }
        // The first sample at or past `distance`, and the one before it.
        let right = self.samples.partition_point(|s| s.distance < distance).clamp(1, self.samples.len() - 1);
        let (l, r) = (&self.samples[right - 1], &self.samples[right]);
        let span = r.distance - l.distance;
        let t = if span > 0.0 { ((distance - l.distance) / span).clamp(0.0, 1.0) } else { 0.0 };
        Some(CurveSample {
            point: l.point.lerp(r.point, t),
            normal: l.normal.lerp(r.normal, t).normalize(),
            distance,
            t: l.t + (r.t - l.t) * t,
        })
    }
}

type CurveIndex = usize;
type SampleIndex = usize;
type AugCurveSampleInfo = (Vec<CurveSample>, CurveLength, PriorDistance);

#[derive(Clone)]
pub struct SubstrokeStepper {
    current_along: f32,
    last_index: Cell<(CurveIndex, SampleIndex)>,
    samples: Vec<AugCurveSampleInfo>,
}

impl SubstrokeStepper {
    pub fn step(&mut self, distance: f32) -> Option<CurveSample> {
        if distance < 0.0 {
            return None;
        }

        let target_distance = self.current_along + distance;
        let last_indices = self.last_index.get();
        SubstrokeStepper::forward_seek(Some(last_indices), target_distance, &self.samples)
            .map(|(c, s, sample)| {
                self.current_along += distance;
                self.last_index.set((c, s));
                sample
            })
    }
    pub fn new(substroke: &SubstrokePath, sample_count: usize) -> Self {
        let mut samples = Vec::new();
        let mut current_point = Vec2::new(0.0, 0.0);
        let mut start_point = None;
        let mut covered_distance = 0.0;
        let mut sampler = Sampler::new(sample_count);
        for cmd in &substroke.commands {
            if let PathCmd::MoveTo(x, y) = cmd {
                current_point = Vec2::new(*x, *y);
                start_point = Some(current_point);
                continue;
            }
            let start = start_point.unwrap_or(current_point);
            let mut curve = Vec::with_capacity(sample_count + 3);
            let length = sampler.sample(cmd, start, current_point, 0.0, &mut curve);
            samples.push((curve, length, covered_distance));
            covered_distance += length;
            current_point = cmd.ending_point().unwrap_or(current_point)
        }
        SubstrokeStepper {
            current_along: 0.0,
            last_index: Cell::new((0, 0)),
            samples,
        }
    }
    pub fn generate_equidistant_samples(&mut self, distance: f32) -> Vec<CurveSample> {
        let mut samples = Vec::new();
        while let Some(sample) = self.step(distance) {
            samples.push(sample);
        }
        samples
    }

    fn forward_seek(starting_indices: Option<(CurveIndex, SampleIndex)>, target_distance: f32, curves: &[AugCurveSampleInfo]) -> Option<(CurveIndex, SampleIndex, CurveSample)> {

        let starting_curve_index = starting_indices.map(|(c, _)| c).unwrap_or(0);
        let mut selected_curve_info = None;
        let mut curve_index = None;
        let curves_to_search = curves[starting_curve_index..].iter().enumerate();
        for (index_offset, info) in curves_to_search {
            let current_index = starting_curve_index + index_offset;
            if info.1 + info.2 >= target_distance {
                selected_curve_info.replace(info);
                curve_index.replace(current_index);
                break;
            }
        }

        let selected_curve = selected_curve_info?;
        let curve_index = curve_index?;
        let samples = &selected_curve.0;
        let prior_distance = selected_curve.2;

        let mut selected_left_sample_index = None;
        // Targets only move on, so in the same curve the search picks up
        // where the last one stopped.
        let starting_sample_index = match starting_indices {
            Some((c, s)) if c == curve_index => s,
            _ => 0,
        };
        let samples_to_search = samples[starting_sample_index..].iter().enumerate();

        for (index_offset, left_sample) in samples_to_search {
            let current_index = starting_sample_index + index_offset;
            let right_sample = &samples.get(current_index + 1)?;
            let left_distance = left_sample.distance + prior_distance;
            let right_distance = right_sample.distance + prior_distance;
            if left_distance <= target_distance && right_distance >= target_distance {
                selected_left_sample_index.replace(current_index);
                break;
            }
        }
        let left_sample_index = selected_left_sample_index?;
        let left_sample = &samples[left_sample_index];
        let right_sample = &samples[left_sample_index + 1];
        let distance_num = target_distance - prior_distance - left_sample.distance;
        let distance_den = right_sample.distance - left_sample.distance;

        let t_in = distance_num / distance_den;
        let point = left_sample.point.lerp(right_sample.point, t_in);
        let normal = left_sample.normal.lerp(right_sample.normal, t_in).normalize();
        let t = left_sample.t + (right_sample.t - left_sample.t) * t_in;
        Some((curve_index, left_sample_index, CurveSample {
            point,
            normal,
            distance: target_distance,
            t,
        }))
    }
}


#[derive(Debug, Clone)]
pub struct SubstrokePath {
    commands: Vec<PathCmd>,
}

impl SubstrokePath {
    pub fn new(commands: Vec<PathCmd>) -> Self {
        SubstrokePath {
            commands,
        }
    }
    /// How far along the subpath each command runs, from and to, as
    /// fractions of its length measured along control polygons (all 0 if
    /// it has none).
    fn spans(&self) -> Vec<(f32, f32)> {
        let (mut current, mut start) = (Vec2::ZERO, Vec2::ZERO);
        let lengths: Vec<f32> = self.commands.iter().map(|cmd| {
            let length = match *cmd {
                PathCmd::MoveTo(x, y) => {
                    start = Vec2::new(x, y);
                    0.0
                }
                PathCmd::ClosePath => current.distance(start),
                _ => cmd.points_within().iter().fold((current, 0.0), |(at, sum), &p| (p, sum + at.distance(p))).1,
            };
            current = cmd.ending_point().unwrap_or(start);
            length
        }).collect();
        let total: f32 = lengths.iter().sum();
        let mut along = 0.0;
        lengths.iter().map(|length| {
            let from = along;
            along += length;
            if total > 0.0 { (from / total, along / total) } else { (0.0, 0.0) }
        }).collect()
    }
    pub fn get_point_samples(&self, distance_interval: f32) -> Vec<CurveSample> {
        let mut stepper = SubstrokeStepper::new(self, 50);
        stepper.generate_equidistant_samples(distance_interval)
    }
}

/// A cubic's points cut in two at `t`: the part before, and after.
fn split_cubic(p: [Vec2; 4], t: f32) -> ([Vec2; 4], [Vec2; 4]) {
    let lerp = |a: Vec2, b: Vec2| a + (b - a) * t;
    let (a, b, c) = (lerp(p[0], p[1]), lerp(p[1], p[2]), lerp(p[2], p[3]));
    let (d, e) = (lerp(a, b), lerp(b, c));
    let f = lerp(d, e);
    ([p[0], a, d, f], [f, e, c, p[3]])
}

fn bc_interp(p0: Vec2, p1: Vec2, p2: Vec2, p3: Vec2, t: f32) -> Vec2 {
    let u = 1.0 - t;
    u * u * u * p0 + 3.0 * u * u * t * p1 + 3.0 * u * t * t * p2 + t * t * t * p3
}

fn bq_interp(p0: Vec2, p1: Vec2, p2: Vec2, t: f32) -> Vec2 {
    let u = 1.0 - t;
    u * u * p0 + 2.0 * u * t * p1 + t * t * p2
}

fn l_interp(p0: Vec2, p1: Vec2, t: f32) -> Vec2 {
    let u = 1.0 - t;
    u * p0 + t * p1
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn bounds_reach_where_curves_do_not_where_their_controls_are() {
        let near = |path: StrokePath, min: (f32, f32), max: (f32, f32)| {
            let (lo, hi) = path.bounds().unwrap();
            let off = lo.distance(Vec2::new(min.0, min.1)).max(hi.distance(Vec2::new(max.0, max.1)));
            assert!(off < 1e-5, "{:?} {:?} for {:?} {:?}", lo, hi, min, max);
        };
        // An arch reaches 3/4 of the way to its control points, and with
        // one of them out past its ends, some way along x too.
        near(StrokePath::new().move_to(0.0, 0.0).cubic_curve_to(0.0, 1.0, 1.0, 1.0, 1.0, 0.0), (0.0, 0.0), (1.0, 0.75));
        near(StrokePath::new().move_to(0.0, 0.0).cubic_curve_to(0.0, 1.0, 2.0, 1.0, 0.0, 0.0), (0.0, 0.0), (8.0 / 9.0, 0.75));
        near(StrokePath::new().move_to(0.0, 0.0).quadratic_curve_to(1.0, 2.0, 2.0, 0.0), (0.0, 0.0), (2.0, 1.0));
        // One that rises, falls and rises again turns twice along y.
        near(StrokePath::new().move_to(0.0, 0.0).cubic_curve_to(1.0, 3.0, 2.0, -3.0, 3.0, 0.0), (0.0, -0.8660254), (3.0, 0.8660254));
        // Lines, moves, and drawing on from where a subpath closed.
        near(StrokePath::new().move_to(1.0, 1.0).line_to(4.0, 2.0).line_to(3.0, 5.0).close_path().line_to(-1.0, 3.0).move_to(2.0, 7.0), (-1.0, 1.0), (4.0, 7.0));
        assert!(StrokePath::new().bounds().is_none());
    }

    #[test]
    fn numbers_are_cut_as_trim_decimals_cuts_them() {
        let mut numbers = vec![0.0, -0.0, 0.3, 0.29999998, 1.3, 12.5, 12.503, 0.01, 0.009999999, -0.001, 99.99, 99.999, 1e-7, 1e-45, 8388607.5, 1e7, 1e30, f32::MAX, f32::INFINITY, f32::NAN];
        let mut bits = 1u32;
        for _ in 0..1_000_000 {
            bits = bits.wrapping_mul(2891336453).wrapping_add(1);
            numbers.push(f32::from_bits(bits));
            // Those the size of canvases' coordinates.
            numbers.push(f32::from_bits(bits % 0x0100_0000 + 0x4300_0000));
        }
        for value in numbers {
            let mut written = Vec::new();
            push_cut_number(&mut written, value);
            assert_eq!(String::from_utf8(written).unwrap(), trim_decimals(&value.to_string(), 2), "{:08x}", value.to_bits());
        }
    }

    #[test]
    fn numbers_are_written_as_display_writes_them() {
        let mut numbers = vec![
            0.0, -0.0, 1.0, -1.0, 0.5, 2.5, 100.0, 1200.0, 0.1, 0.3, 1e-5, 1e-7, 1e7, 1e13, 1e16, 1e30,
            f32::MIN, f32::MAX, f32::MIN_POSITIVE, 1e-45, f32::INFINITY, f32::NEG_INFINITY, f32::NAN,
            // Exactly between two shortest spellings.
            53.0390625, -53.0390625, 3.0517578e-5, 8388607.5,
        ];
        // Across all sizes, and all that land on few binary places.
        let mut bits = 1u32;
        for _ in 0..1_000_000 {
            bits = bits.wrapping_mul(2891336453).wrapping_add(1);
            numbers.push(f32::from_bits(bits));
            numbers.push(f32::from_bits(bits & 0xffff_f000));
        }
        for value in numbers {
            let mut written = Vec::new();
            push_number(&mut written, value);
            assert_eq!(String::from_utf8(written).unwrap(), value.to_string(), "{:08x}", value.to_bits());
        }
    }

    fn cubic_ends(path: &StrokePath) -> Vec<Vec2> {
        path.commands.iter().filter_map(|cmd| match cmd {
            PathCmd::MoveTo(x, y) | PathCmd::CubicCurveTo(_, _, _, _, x, y) => Some(Vec2::new(*x, *y)),
            _ => None,
        }).collect()
    }

    fn close(a: Vec2, b: Vec2) -> bool {
        (a - b).length() < 1e-4
    }

    fn parsed(data: &str) -> String {
        data.parse::<StrokePath>().unwrap_or_else(|e| panic!("{:?}: {}", data, e)).to_string().trim_end().to_string()
    }

    #[test]
    fn parses_absolute_commands() {
        assert_eq!(parsed("M 0 0 L 1 1 C 1 2 3 4 5 6 Q 7 8 9 10 Z"), "M 0 0 L 1 1 C 1 2 3 4 5 6 Q 7 8 9 10 Z");
    }

    #[test]
    fn parses_relative_and_axis_commands() {
        assert_eq!(parsed("m 1 1 l 2 0 h 3 v 4 z l 1 1"), "M 1 1 L 3 1 L 6 1 L 6 5 Z L 2 2");
        assert_eq!(parsed("M 1 1 H 5 V 7"), "M 1 1 L 5 1 L 5 7");
    }

    #[test]
    fn parses_compact_numbers_and_repeated_arguments() {
        // Extra pairs after a moveto are linetos; commas and signs separate.
        assert_eq!(parsed("M0,0 1,1 2,2"), "M 0 0 L 1 1 L 2 2");
        assert_eq!(parsed("M.5.5-1-1"), "M 0.5 0.5 L -1 -1");
        assert_eq!(parsed("M1e1,2E-1 L+3-4"), "M 10 0.2 L 3 -4");
        assert_eq!(parsed("M0 0 L1 1 2 2"), "M 0 0 L 1 1 L 2 2");
    }

    #[test]
    fn smooth_curves_reflect_the_previous_control_point() {
        assert_eq!(parsed("M0 0 C 1 1 2 1 3 0 S 5 -1 6 0"), "M 0 0 C 1 1 2 1 3 0 C 4 -1 5 -1 6 0");
        assert_eq!(parsed("M0 0 Q 1 1 2 0 T 4 0"), "M 0 0 Q 1 1 2 0 Q 3 -1 4 0");
        // Without a curve before them, the control point is the current point.
        assert_eq!(parsed("M0 0 L 1 0 S 2 1 3 0"), "M 0 0 L 1 0 C 1 0 2 1 3 0");
    }

    #[test]
    fn quadratics_convert_to_the_same_curve() {
        let quad = StrokePath::new().move_to(0.0, 0.0).quadratic_curve_to(1.0, 2.0, 2.0, 0.0)
            .move_to(5.0, 5.0).line_to(6.0, 5.0).quadratic_curve_to(7.0, 7.0, 8.0, 5.0);
        let cubic = quad.to_cubics();
        let PathCmd::CubicCurveTo(x1, y1, x2, y2, x, y) = cubic.commands[1] else { panic!("{}", cubic) };
        for (got, want) in [(x1, 2.0 / 3.0), (y1, 4.0 / 3.0), (x2, 4.0 / 3.0), (y2, 4.0 / 3.0), (x, 2.0), (y, 0.0)] {
            assert!((got - want).abs() < 1e-5, "{}", cubic);
        }
        assert!(cubic.commands.iter().all(|c| matches!(c, PathCmd::MoveTo(..) | PathCmd::CubicCurveTo(..))), "{}", cubic);
        // Same points along the way, not just the same ends. (Only the
        // quadratic: a line written as a cubic has the same shape but is
        // sampled slightly differently.)
        let quad = StrokePath::new().move_to(0.0, 0.0).quadratic_curve_to(1.0, 2.0, 2.0, 0.0);
        let (a, b) = (quad.sample_points_along(0.05), quad.to_cubics().sample_points_along(0.05));
        assert_eq!(a.len(), b.len());
        for (p, q) in a.iter().zip(&b) {
            assert!((p.point - q.point).length() < 1e-3, "{:?} vs {:?}", p.point, q.point);
        }
    }

    #[test]
    fn rejects_bad_path_data() {
        for (data, want) in [
            ("L 1 1", "must start with a moveto"),
            ("M 1", "'M' expects more numbers"),
            ("M 0 0 C 1 2 3", "'C' expects more numbers"),
            ("M 0 0 A 1 1 0 0 1 2 2", "arcs"),
            ("M 0 0 X 1 1", "unknown path command 'X'"),
            ("M 0 0 # 1", "unexpected '#'"),
            ("M 0 0 Z 1", "unexpected number after 'Z'"),
        ] {
            let err = data.parse::<StrokePath>().err().unwrap_or_else(|| panic!("{:?} should fail", data));
            assert!(err.contains(want), "{:?}: {}", data, err);
        }
    }

    #[test]
    fn arc_splits_into_quarter_segments_and_hits_endpoints() {
        let center = Vec2::new(1.0, 2.0);
        // 270 degrees: three segments, ending at angle 3pi/2.
        let path = StrokePath::arc(center, 2.0, 0.0, 1.5 * std::f32::consts::PI);
        let ends = cubic_ends(&path);
        assert_eq!(ends.len(), 4); // move_to + 3 cubics
        assert!(close(ends[0], Vec2::new(3.0, 2.0)));
        assert!(close(ends[1], Vec2::new(1.0, 4.0)));
        assert!(close(ends[3], Vec2::new(1.0, 0.0)));
    }

    #[test]
    fn retracing_draws_each_subpath_again_and_again_astray() {
        let path = StrokePath::line(Vec2::new(0.0, 0.0), Vec2::new(100.0, 0.0))
            .move_to(0.0, 50.0).quadratic_curve_to(50.0, 80.0, 100.0, 50.0).close_path();
        let mut rng = StdRng::seed_from_u64(3);
        let retraced = path.retraced(4, 5.0, &mut rng);
        let (subpaths, passes) = (path.to_substrokes(), retraced.to_substrokes());
        assert_eq!(passes.len(), 8, "{}", retraced);
        for (i, pass) in passes.iter().enumerate() {
            // Passes of a subpath follow one another, each its shape.
            let original = &subpaths[i / 4];
            assert_eq!(pass.commands.len(), original.commands.len());
            let (old, new) = (StrokePath { commands: original.commands.clone() }, StrokePath { commands: pass.commands.clone() });
            let moved: Vec<Vec2> = old.points_within().iter().zip(new.points_within()).map(|(a, b)| b - *a).collect();
            assert!(moved.iter().all(|d| d.length() <= 5.0 + 1e-4), "{:?}", moved);
            // Ends stray independently, everything between moving on a line
            // from one offset to the other.
            assert!((moved[0] - moved[moved.len() - 1]).length() > 1e-3, "{:?}", moved);
        }
        // A line stretches by no more than its ends stray.
        let PathCmd::MoveTo(x0, y0) = passes[1].commands[0] else { panic!() };
        let PathCmd::LineTo(x1, y1) = passes[1].commands[1] else { panic!() };
        assert!((Vec2::new(x1 - x0, y1 - y0).length() - 100.0).abs() <= 10.0);
        // The control point of the curve moves halfway between its ends'.
        let curve: Vec<Vec2> = StrokePath { commands: passes[5].commands.clone() }.points_within();
        let original: Vec<Vec2> = StrokePath { commands: subpaths[1].commands.clone() }.points_within();
        let d: Vec<Vec2> = curve.iter().zip(&original).map(|(a, b)| *a - *b).collect();
        assert!(close(d[1], (d[0] + d[2]) / 2.0), "{:?}", d);
        // Seeded; and no jitter retraces exactly.
        assert_eq!(path.retraced(4, 5.0, &mut StdRng::seed_from_u64(3)).to_string(), retraced.to_string());
        let twice = StrokePath::line(Vec2::new(0.0, 0.0), Vec2::new(100.0, 0.0))
            .move_to(0.0, 0.0).line_to(100.0, 0.0)
            .move_to(0.0, 50.0).quadratic_curve_to(50.0, 80.0, 100.0, 50.0).close_path()
            .move_to(0.0, 50.0).quadratic_curve_to(50.0, 80.0, 100.0, 50.0).close_path();
        assert_eq!(path.retraced(2, 0.0, &mut rng).to_string(), twice.to_string());
    }

    #[test]
    fn point_jitter_moves_every_point_on_its_own() {
        let path = StrokePath::line(Vec2::new(0.0, 0.0), Vec2::new(100.0, 0.0))
            .move_to(0.0, 50.0).cubic_curve_to(30.0, 80.0, 70.0, 80.0, 100.0, 50.0).close_path();
        let jittered = path.point_jittered(5.0, &mut StdRng::seed_from_u64(3));
        assert_eq!(jittered.commands.len(), path.commands.len());
        let moved: Vec<Vec2> = path.points_within().iter().zip(jittered.points_within()).map(|(a, b)| b - *a).collect();
        assert!(moved.iter().all(|d| d.length() <= 5.0 + 1e-4), "{:?}", moved);
        // Each point its own way: the curve's control points don't move
        // with its ends.
        assert!(moved.windows(2).all(|w| (w[0] - w[1]).length() > 1e-3), "{:?}", moved);
        // Seeded; and none moves nothing.
        assert_eq!(path.point_jittered(5.0, &mut StdRng::seed_from_u64(3)).to_string(), jittered.to_string());
        assert_eq!(path.point_jittered(0.0, &mut StdRng::seed_from_u64(3)).to_string(), path.to_string());
    }

    #[test]
    fn arc_runs_backwards_for_negative_sweep() {
        let path = StrokePath::arc(Vec2::new(0.0, 0.0), 1.0, 0.0, -std::f32::consts::FRAC_PI_2);
        let ends = cubic_ends(&path);
        assert_eq!(ends.len(), 2);
        assert!(close(ends[1], Vec2::new(0.0, -1.0)));
    }
}
