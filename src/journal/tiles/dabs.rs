//! Strokes made ready for the GPU: their dabs placed, and which of them
//! each tile of the render has to draw.

use std::sync::Mutex;

use parry2d::math::Vec2;
use rayon::prelude::*;

use super::brush::{Law, Slots, TileBrush, Walked};
use super::fills::{self, Laid};
use super::{Stroke, BAND, TILE};
use crate::journal::canvas::color_jitter::Shift;
use crate::journal::darkly::{self, Trace, View};
use crate::journal::gradient::Gradient;

/// Dabs of a stroke that a tile has to draw, one after another, or `Run`s of
/// them, or a fill's records of the tile (`fills`): the tile (its column, and
/// its row in the high half), the stroke, the first of them among its
/// brush's, and how many.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Entry {
    pub tile: u32,
    pub stroke: u32,
    pub first: u32,
    pub count: u32,
}

/// A stroke Darkly would draw whole, one of a path's subpaths: its brush,
/// the pass it's of, its uniforms among its brush's, and how it's laid down
/// (`Walked::laid`).
#[derive(Clone, Copy, Debug)]
pub struct Row {
    pub brush: u32,
    pub pass: u32,
    pub uniforms: u32,
    pub laid: [f32; 2],
}

/// A stroke that goes by the ink that's under it (`Law::reads`): which row
/// it is, its runs of dabs, the most dabs it could have, and the tiles that
/// have any of the ink, or that it draws on.
pub struct Reader {
    pub row: u32,
    pub first: u32,
    pub runs: u32,
    pub dabs: u32,
    pub tiles: Vec<u32>,
}

/// A brush's share of some strokes: its dabs' records, or the runs they're
/// in, how many of either, and its strokes' uniforms. Or the fills' share,
/// theirs of their tiles, and theirs.
#[derive(Clone, Default)]
pub struct Share {
    pub records: Vec<u8>,
    pub dabs: u32,
    pub uniforms: Vec<u8>,
    pub rows: u32,
}

/// Some strokes, one after another, ready to draw. Numbers of strokes and
/// dabs count from the first here.
pub struct Ready {
    pub rows: Vec<Row>,
    /// By brush.
    pub shares: Vec<Share>,
    /// By band of rows of tiles (`BAND`), in the strokes' order.
    pub entries: Vec<Vec<Entry>>,
    /// The points their passes' gradients run along, by pass, for those
    /// that need them.
    pub points: Vec<(u32, Vec<(Vec2, f32, Shift)>)>,
    pub readers: Vec<Reader>,
}

impl Ready {
    /// About how much there is to send the GPU.
    pub fn bytes(&self) -> usize {
        self.shares.iter().map(|share| share.records.len()).sum::<usize>()
            + self.entries.iter().map(|entries| entries.len() * 16).sum::<usize>()
            + self.points.iter().map(|(_, points)| points.len() * 32).sum::<usize>()
    }
}

/// About how many of the points its pen passes a part of a stroke has, if
/// it's placed in parts.
const PART_POINTS: usize = 1 << 14;

/// Room for a thread to work in.
pub struct Room {
    slots: Slots,
    /// Each tile's last entry, by its place in its band's.
    last: Vec<u32>,
}

/// What strokes are drawn with and on.
pub struct Scene<'a> {
    /// Each with whether it's drawn the quick way, from runs of dabs. `None`
    /// is for fills.
    pub brushes: &'a [(Option<&'a TileBrush>, bool)],
    /// Each pass's gradient, if its colours need its strokes' points.
    pub gradients: &'a [Option<&'a Gradient>],
    /// Whether each pass is drawn in white, to be coloured after.
    pub white: &'a [bool],
    pub view: View,
    /// The render's size.
    pub size: (u32, u32),
    /// Rooms no thread is using.
    pub rooms: Mutex<Vec<Room>>,
}

impl Scene<'_> {
    fn across(&self) -> u32 {
        self.size.0.div_ceil(TILE)
    }

    pub fn bands(&self) -> usize {
        self.size.1.div_ceil(TILE * BAND) as usize
    }

    fn room(&self) -> Room {
        Room { slots: Slots::new(), last: vec![u32::MAX; (self.across() * self.size.1.div_ceil(TILE)) as usize] }
    }

    /// Place some strokes' dabs. They come in parts, one after another, each
    /// with how many of the strokes end in it: one whose pen goes a long way
    /// is placed by several threads, each a part of it.
    pub fn place(&self, strokes: &[Stroke]) -> Vec<(Ready, usize)> {
        let mut parts = vec![(self.nothing(), 0)];
        for stroke in strokes {
            let (ready, ended) = parts.last_mut().expect("there's always one");
            if self.brushes[stroke.brush as usize].0.is_none() {
                self.place_fill(ready, stroke);
                *ended += 1;
                continue;
            }
            let traces = darkly::trace(stroke.stroke, stroke.seed, self.white[stroke.pass as usize], &self.view);
            let mut shares: Vec<&[Trace]> = Vec::new();
            let mut rest = &traces[..];
            while !rest.is_empty() {
                let mut points = 0;
                let (share, more) = rest.split_at(rest.iter().take_while(|trace| {
                    let room = points < PART_POINTS;
                    points += trace.points.len();
                    room
                }).count());
                shares.push(share);
                rest = more;
            }
            if shares.len() > 1 {
                parts.extend(shares.into_par_iter().map(|share| {
                    let mut ready = self.nothing();
                    self.place_traces(&mut ready, stroke, share);
                    (ready, 0)
                }).collect::<Vec<_>>());
                parts.last_mut().expect("just added").1 = 1;
                parts.push((self.nothing(), 0));
            } else {
                self.place_traces(ready, stroke, &traces);
                *ended += 1;
            }
        }
        parts.retain(|(ready, ended)| *ended > 0 || !ready.rows.is_empty() || !ready.points.is_empty());
        parts
    }

    /// Room for some strokes.
    fn nothing(&self) -> Ready {
        Ready { rows: Vec::new(), shares: vec![Share::default(); self.brushes.len()], entries: vec![Vec::new(); self.bands()], points: Vec::new(), readers: Vec::new() }
    }

    /// Place the dabs of some of a stroke's subpaths.
    fn place_traces(&self, ready: &mut Ready, stroke: &Stroke, traces: &[Trace]) {
        let (Some(brush), quick) = self.brushes[stroke.brush as usize] else { unreachable!("a fill has no subpaths") };
        let mut room = self.rooms.lock().unwrap().pop().unwrap_or_else(|| self.room());
        if let Some(gradient) = self.gradients[stroke.pass as usize] {
            if ready.points.last().is_none_or(|(of, _)| *of != stroke.pass) {
                ready.points.push((stroke.pass, Vec::new()));
            }
            ready.points.last_mut().expect("just added").1.extend(darkly::coloured_from(traces, gradient));
        }
        let share = &mut ready.shares[stroke.brush as usize];
        let size = darkly::stroke_brush(stroke.stroke).size * self.view.brush_scale;
        for trace in traces {
            let row = ready.rows.len() as u32;
            let first = share.dabs;
            let mut dab = first;
            // The tiles a stroke that goes by what's there is on.
            let (reads, warps) = (brush.law.reads(), matches!(brush.law, Law::Warp { .. }));
            let (mut tiles, mut most) = (Vec::new(), 0);
            let mut add = |dab: u32, x: u32, y: u32| {
                let entries = &mut ready.entries[(y / BAND) as usize];
                let last = &mut room.last[(y * self.across() + x) as usize];
                let tile = x | y << 16;
                match entries.get_mut(*last as usize) {
                    // (All of one that pushes the ink along is worked
                    // out in every tile of it.)
                    Some(e) if e.tile == tile && e.stroke == row && (warps || e.first + e.count == dab) => e.count += !warps as u32,
                    e => {
                        if reads && e.is_none_or(|e| e.tile != tile || e.stroke != row) {
                            tiles.push(tile);
                        }
                        *last = entries.len() as u32;
                        entries.push(Entry { tile, stroke: row, first: if warps { first } else { dab }, count: 1 });
                    }
                }
            };
            let Walked { dabs, uniforms, laid } = if quick {
                brush.walk_in_runs(trace, size, self.size, &mut room.slots, &mut share.records, |run, reach| {
                    self.tiles_along(run.at, run.end(), reach, |x, y| add(dab, x, y));
                    dab += 1;
                    most = run.first + run.count;
                })
            } else {
                brush.walk(trace, size, self.size, &mut room.slots, &mut share.records, |at, reach| {
                    self.tiles_reached(at, reach, |x, y| add(dab, x, y));
                    dab += 1;
                })
            };
            if dabs == 0 {
                continue;
            }
            share.dabs += dabs;
            if reads {
                for tile in tiles.iter().filter(|_| warps) {
                    let last = room.last[((tile >> 16) * self.across() + (tile & 0xffff)) as usize];
                    ready.entries[((tile >> 16) / BAND) as usize][last as usize].count = dabs;
                }
                if !tiles.is_empty() {
                    ready.readers.push(Reader { row, first, runs: dabs, dabs: most, tiles });
                }
            }
            // Most of a path's subpaths, and most strokes in a row, are
            // drawn in the same colour.
            if share.rows == 0 || !share.uniforms.ends_with(&uniforms) {
                share.uniforms.extend(uniforms);
                share.rows += 1;
            }
            ready.rows.push(Row { brush: stroke.brush, pass: stroke.pass, uniforms: share.rows - 1, laid });
        }
        self.rooms.lock().unwrap().push(room);
    }

    /// Place a fill.
    fn place_fill(&self, ready: &mut Ready, stroke: &Stroke) {
        let Some(laid) = stroke.stroke.fill.as_ref().and_then(|fill| Laid::new(stroke.stroke, fill, stroke.seed, self.size, &self.view)) else { return };
        let share = &mut ready.shares[stroke.brush as usize];
        let row = ready.rows.len() as u32;
        laid.tiles(|x, y, records| {
            ready.entries[(y / BAND) as usize].push(Entry { tile: x | y << 16, stroke: row, first: share.dabs, count: records.len() as u32 });
            share.records.extend_from_slice(bytemuck::cast_slice(records));
            share.dabs += records.len() as u32;
        });
        // (Each takes as many places among the uniforms as it needs.)
        let places = (laid.uniforms.len() / fills::UNIFORMS) as u32;
        if share.rows == 0 || !share.uniforms.ends_with(&laid.uniforms) {
            share.uniforms.extend(laid.uniforms);
            share.rows += places;
        }
        ready.rows.push(Row { brush: stroke.brush, pass: stroke.pass, uniforms: share.rows - places, laid: [1.0; 2] });
    }

    /// The tiles with a pixel whose centre is nearer than `reach` to a line
    /// from `from` to `to`, and perhaps a few beside it.
    fn tiles_along(&self, from: [f32; 2], to: [f32; 2], reach: f32, mut each: impl FnMut(u32, u32)) {
        // A little over, for the GPU's rounding, and a run's.
        let reach = reach + 0.05;
        if from == to {
            return self.tiles_reached(from, reach, each);
        }
        let [across, down] = [to[0] - from[0], to[1] - from[1]];
        let length = across.hypot(down);
        let (top, bottom) = (from[1].min(to[1]), from[1].max(to[1]));
        for y in span(top - reach, bottom + reach, self.size.1) {
            let rows = [(y * TILE) as f32 + 0.5, ((y + 1) * TILE) as f32 - 0.5];
            // The part of the line within reach of the tiles' rows, and from
            // that the columns.
            let part = |row: f32| if down == 0.0 { 0.0 } else { (row - from[1]) / down };
            let ends = [part(rows[0] - reach), part(rows[1] + reach)];
            let [first, last] = if down == 0.0 { [0.0, 1.0] } else { [ends[0].min(ends[1]).max(0.0), ends[0].max(ends[1]).min(1.0)] };
            let ends = [from[0] + across * first, from[0] + across * last];
            for x in span(ends[0].min(ends[1]) - reach, ends[0].max(ends[1]) + reach, self.size.0) {
                // Some beside a slanting line are still too far off.
                let half = (TILE - 1) as f32 * 0.5;
                let [right, below] = [x, y].map(|i| (i * TILE) as f32 + 0.5 + half);
                let off = ((right - from[0]) * down - (below - from[1]) * across).abs() / length;
                if off < reach + half * (across.abs() + down.abs()) / length {
                    each(x, y);
                }
            }
        }
    }

    /// The tiles with a pixel whose centre is nearer than `reach` to `at`.
    fn tiles_reached(&self, at: [f32; 2], reach: f32, mut each: impl FnMut(u32, u32)) {
        // A little over, for the GPU's rounding.
        let reach = reach + 0.01;
        for y in span(at[1] - reach, at[1] + reach, self.size.1) {
            let top = (y * TILE) as f32 + 0.5;
            let down = (top - at[1]).max(at[1] - top - (TILE - 1) as f32).max(0.0);
            let half = (reach * reach - down * down).max(0.0).sqrt();
            for x in span(at[0] - half, at[0] + half, self.size.0) {
                each(x, y);
            }
        }
    }
}

/// The tiles of the pixels with centres from `from` to `to`, along a side
/// `size` pixels long.
fn span(from: f32, to: f32, size: u32) -> std::ops::Range<u32> {
    let (first, last) = ((from - 0.5).ceil().max(0.0) as u32, (to - 0.5).floor());
    if last < first as f32 { 0..0 } else { first / TILE..(last as u32).min(size - 1) / TILE + 1 }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::journal::affine::Affine;
    use crate::journal::brushes::builtins;
    use crate::journal::canvas::{Brush, ColoredStroke, PressureProfile, StrokeColor, StrokeStyle};
    use crate::journal::gradient::GradientKind;
    use crate::journal::paths::StrokePath;

    #[test]
    fn a_long_stroke_placed_in_parts_is_placed_as_it_would_be_whole() {
        let graph = builtins()["Ink Pen"].clone();
        let tiles = TileBrush::new(&graph.graph_at(1.0), 100.0).unwrap();
        let stroke = |subpaths: usize| {
            let path = (0..subpaths).map(|i| 5.0 + i as f32 * 0.7).fold(StrokePath::new(), |path, y| {
                path.move_to(10.0, y).cubic_curve_to(200.0, y + 90.0, 300.0, y - 60.0, 500.0, y + 10.0)
            });
            let brush = Brush { graph: graph.clone(), size: 3.0, min_pressure: 0.2, max_pressure: 0.9, pressure_profile: PressureProfile::Ramp, pool: 0.3, pool_depth: 0.25, pressure_variation: 0.2, variation_length: 40.0 };
            let style = StrokeStyle { width: 1.0, color: StrokeColor::Solid("#400".to_string()), color_jitter: None, brush: Some(brush) };
            ColoredStroke { path, style, seed: None, ink: None, commits: None, fill: None }
        };
        let gradient = Gradient { stops: vec![(0.0, [1.0, 0.0, 0.0, 1.0]), (1.0, [0.0, 0.0, 1.0, 1.0])], kind: GradientKind::Along, transform: Affine::IDENTITY };
        let size = (520, 400);
        let scene = Scene {
            brushes: &[(Some(&tiles), true)], gradients: &[Some(&gradient)], white: &[true],
            view: View { page_origin: Vec2::ZERO, offset: (0.0, 0.0), ratio: Vec2::new(1.0, 1.0), brush_scale: 1.0 }, size, rooms: Mutex::default(),
        };
        let strokes = [stroke(3), stroke(400), stroke(2)];
        let strokes: Vec<Stroke> = strokes.iter().zip([4, 7, 407]).map(|(stroke, seed)| Stroke { stroke, seed, brush: 0, pass: 0 }).collect();

        // The one in the middle goes far enough to be placed in parts, which
        // it ends in the last of.
        let parts = scene.place(&strokes);
        let ended: Vec<usize> = parts.iter().map(|(_, ended)| *ended).collect();
        assert!(ended.len() > 5 && ended[1..ended.len() - 2].iter().all(|n| *n == 0), "{ended:?}");
        assert_eq!((ended[0], &ended[ended.len() - 2..]), (1, &[1, 1][..]));

        let mut whole = scene.nothing();
        for stroke in &strokes {
            scene.place_traces(&mut whole, stroke, &darkly::trace(stroke.stroke, stroke.seed, true, &scene.view));
        }
        let records: Vec<u8> = parts.iter().flat_map(|(ready, _)| ready.shares[0].records.iter().copied()).collect();
        assert!(records == whole.shares[0].records, "the same dabs");
        let points: Vec<_> = parts.iter().flat_map(|(ready, _)| ready.points.iter().flat_map(|(_, points)| points)).collect();
        assert!(points.iter().copied().eq(&whole.points[0].1), "the same points to be coloured from");
        // Each tile's strokes and dabs, numbered from the first of them all.
        let (mut rows, mut dabs, mut entries) = (0, 0, vec![Vec::new(); scene.bands()]);
        for (ready, _) in &parts {
            for (all, some) in entries.iter_mut().zip(&ready.entries) {
                all.extend(some.iter().map(|e| Entry { stroke: e.stroke + rows, first: e.first + dabs, ..*e }));
            }
            rows += ready.rows.len() as u32;
            dabs += ready.shares[0].dabs;
        }
        assert_eq!((rows as usize, dabs), (whole.rows.len(), whole.shares[0].dabs));
        assert!(entries == whole.entries, "in the same tiles");
    }

    #[test]
    fn dabs_reach_every_tile_they_have_a_pixel_in() {
        let size = (200, 90);
        let view = View { page_origin: Vec2::ZERO, offset: (0.0, 0.0), ratio: Vec2::new(1.0, 1.0), brush_scale: 1.0 };
        let scene = Scene { brushes: &[], gradients: &[], white: &[], view, size, rooms: Mutex::default() };
        // A run of dabs reaches every tile any of them does, and not many
        // more.
        for (from, to, reach) in [([20.0, 30.0], [95.0, 31.5], 3.0), ([15.9, 80.1], [40.0, 2.0], 0.6), ([100.3, 40.7], [101.0, 88.0], 9.0), ([-30.0, 70.0], [230.0, 10.0], 7.0), ([60.0, 60.0], [60.0, 61.0], 12.0)] {
            let mut reached = Vec::new();
            scene.tiles_along(from, to, reach, |x, y| reached.push((x, y)));
            let mut needed: Vec<(u32, u32)> = Vec::new();
            for i in 0..=200 {
                let t = i as f32 / 200.0;
                scene.tiles_reached([from[0] + (to[0] - from[0]) * t, from[1] + (to[1] - from[1]) * t], reach, |x, y| needed.push((x, y)));
            }
            needed.sort_by_key(|(x, y)| (*y, *x));
            needed.dedup();
            assert!(needed.iter().all(|tile| reached.contains(tile)), "{from:?} to {to:?}, {reach}: {needed:?} of {reached:?}");
            assert!(reached.len() <= needed.len() + needed.len() / 3 + 1, "{from:?} to {to:?}, {reach}: {} for {}", reached.len(), needed.len());
            assert!(reached.is_sorted_by_key(|(x, y)| (*y, *x)) && reached.windows(2).all(|w| w[0] != w[1]));
        }
        for (at, reach) in [([20.0, 30.0], 3.0), ([15.9, 16.1], 0.6), ([100.3, 40.7], 47.0), ([-5.0, 88.0], 9.0), ([199.0, -3.0], 20.0), ([64.0, 64.0], 0.5), ([90.0, 45.0], 300.0)] {
            let mut reached = Vec::new();
            scene.tiles_reached(at, reach, |x, y| reached.push((x, y)));
            let mut needed: Vec<(u32, u32)> = (0..size.1).flat_map(|y| (0..size.0).map(move |x| (x, y)))
                .filter(|(x, y)| (*x as f32 + 0.5 - at[0]).hypot(*y as f32 + 0.5 - at[1]) < reach)
                .map(|(x, y)| (x / TILE, y / TILE)).collect();
            needed.sort_by_key(|(x, y)| (*y, *x));
            needed.dedup();
            assert!(needed.iter().all(|tile| reached.contains(tile)), "{at:?}, {reach}: {needed:?} of {reached:?}");
            assert!(reached.len() <= needed.len() + 1, "{at:?}, {reach}: {} for {}", reached.len(), needed.len());
            assert!(reached.is_sorted_by_key(|(x, y)| (*y, *x)) && reached.windows(2).all(|w| w[0] != w[1]));
        }
    }
}
