//! Strokes made ready for the GPU: their dabs placed, and which of them
//! each tile of the render has to draw.

use parry2d::math::Vec2;

use super::brush::{Slots, TileBrush, Walked};
use super::{Stroke, BAND, TILE};
use crate::journal::canvas::color_jitter::Shift;
use crate::journal::darkly::{self, View};
use crate::journal::gradient::Gradient;

/// Dabs of a stroke that a tile has to draw, one after another: the tile
/// (its column, and its row in the high half), the stroke, the first dab
/// among its brush's, and how many.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Entry {
    pub tile: u32,
    pub stroke: u32,
    pub first: u32,
    pub count: u32,
}

/// A stroke Darkly would draw whole, one of a path's subpaths: its brush,
/// the pass it's of, its uniforms among its brush's, and how strongly its
/// wash and its build-up are laid down.
#[derive(Clone, Copy, Debug)]
pub struct Row {
    pub brush: u32,
    pub pass: u32,
    pub uniforms: u32,
    pub wash: f32,
    pub build: f32,
}

/// A brush's share of some strokes: its dabs' records, and its strokes'
/// uniforms.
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
}

impl Ready {
    /// About how much there is to send the GPU.
    pub fn bytes(&self) -> usize {
        self.shares.iter().map(|share| share.records.len()).sum::<usize>()
            + self.entries.iter().map(|entries| entries.len() * 16).sum::<usize>()
            + self.points.iter().map(|(_, points)| points.len() * 32).sum::<usize>()
    }
}

/// Room for a thread to work in.
pub struct Room {
    slots: Slots,
    /// Each tile's last entry, by its place in its band's.
    last: Vec<u32>,
}

/// What strokes are drawn with and on.
pub struct Scene<'a> {
    pub brushes: &'a [&'a TileBrush],
    /// Each pass's gradient, if its colours need its strokes' points.
    pub gradients: &'a [Option<&'a Gradient>],
    /// Whether each pass is drawn in white, to be coloured after.
    pub white: &'a [bool],
    pub view: View,
    /// The render's size.
    pub size: (u32, u32),
}

impl Scene<'_> {
    fn across(&self) -> u32 {
        self.size.0.div_ceil(TILE)
    }

    pub fn bands(&self) -> usize {
        self.size.1.div_ceil(TILE * BAND) as usize
    }

    pub fn room(&self) -> Room {
        Room { slots: Slots::new(), last: vec![u32::MAX; (self.across() * self.size.1.div_ceil(TILE)) as usize] }
    }

    /// Place some strokes' dabs.
    pub fn place(&self, room: &mut Room, strokes: &[Stroke]) -> Ready {
        let mut ready = Ready { rows: Vec::new(), shares: vec![Share::default(); self.brushes.len()], entries: vec![Vec::new(); self.bands()], points: Vec::new() };
        for stroke in strokes {
            let pass = stroke.pass as usize;
            let traces = darkly::trace(stroke.stroke, stroke.seed, self.white[pass], &self.view);
            if let Some(gradient) = self.gradients[pass] {
                if ready.points.last().is_none_or(|(of, _)| *of != stroke.pass) {
                    ready.points.push((stroke.pass, Vec::new()));
                }
                ready.points.last_mut().expect("just added").1.extend(darkly::coloured_from(&traces, gradient));
            }
            let brush = self.brushes[stroke.brush as usize];
            let share = &mut ready.shares[stroke.brush as usize];
            let size = darkly::stroke_brush(stroke.stroke).size * self.view.brush_scale;
            for trace in &traces {
                let row = ready.rows.len() as u32;
                let mut dab = share.dabs;
                let Walked { dabs, uniforms, wash, build } = brush.walk(trace, size, self.size, &mut room.slots, &mut share.records, |at, reach| {
                    self.tiles_reached(at, reach, |x, y| {
                        let entries = &mut ready.entries[(y / BAND) as usize];
                        let last = &mut room.last[(y * self.across() + x) as usize];
                        let tile = x | y << 16;
                        match entries.get_mut(*last as usize) {
                            Some(e) if e.tile == tile && e.stroke == row && e.first + e.count == dab => e.count += 1,
                            _ => {
                                *last = entries.len() as u32;
                                entries.push(Entry { tile, stroke: row, first: dab, count: 1 });
                            }
                        }
                    });
                    dab += 1;
                });
                if dabs == 0 {
                    continue;
                }
                share.dabs += dabs;
                // Most of a path's subpaths, and most strokes in a row, are
                // drawn in the same colour.
                if share.rows == 0 || !share.uniforms.ends_with(&uniforms) {
                    share.uniforms.extend(uniforms);
                    share.rows += 1;
                }
                ready.rows.push(Row { brush: stroke.brush, pass: stroke.pass, uniforms: share.rows - 1, wash, build });
            }
        }
        ready
    }

    /// The tiles with a pixel whose centre is nearer than `reach` to `at`.
    fn tiles_reached(&self, at: [f32; 2], reach: f32, mut each: impl FnMut(u32, u32)) {
        // A little over, for the GPU's rounding.
        let reach = reach + 0.01;
        // The tiles of the pixels with centres from `from` to `to`.
        let span = |from: f32, to: f32, size: u32| {
            let (first, last) = ((from - 0.5).ceil().max(0.0) as u32, (to - 0.5).floor());
            if last < first as f32 { 0..0 } else { first / TILE..(last as u32).min(size - 1) / TILE + 1 }
        };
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

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_dab_reaches_every_tile_it_has_a_pixel_in() {
        let size = (200, 90);
        let view = View { page_origin: Vec2::ZERO, offset: (0.0, 0.0), ratio: Vec2::new(1.0, 1.0), brush_scale: 1.0 };
        let scene = Scene { brushes: &[], gradients: &[], white: &[], view, size };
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
