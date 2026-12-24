//! What each tile of a render has to draw, in order, sorted into jobs for
//! the GPU: a job draws with one brush, on any number of tiles.

use rayon::prelude::*;

use super::dabs::{Ready, Row};
use super::BAND;

/// Where some strokes' rows and each brush's dabs and uniforms start among
/// all those drawn together.
pub struct Start {
    pub row: u32,
    pub dabs: Vec<u32>,
    pub uniforms: Vec<u32>,
}

impl Start {
    /// The start of each of `ready`, one after another.
    pub fn of_each(ready: &[Ready]) -> Vec<Start> {
        let brushes = ready.first().map_or(0, |r| r.shares.len());
        let mut next = Start { row: 0, dabs: vec![0; brushes], uniforms: vec![0; brushes] };
        ready.iter().map(|r| {
            let start = Start { row: next.row, dabs: next.dabs.clone(), uniforms: next.uniforms.clone() };
            next.row += r.rows.len() as u32;
            for (b, share) in r.shares.iter().enumerate() {
                next.dabs[b] += share.dabs;
                next.uniforms[b] += share.rows;
            }
            start
        }).collect()
    }
}

/// The tiles a brush has something to draw on at the same time.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Job {
    /// Its number, or the one after the last brush's for tiles where a pass
    /// ends with nothing more to draw.
    pub brush: u32,
    /// Its tiles, among the schedule's.
    pub first: u32,
    pub tiles: u32,
}

/// Jobs to do one after another. No two at a time are on the same tile, and
/// a tile's come in the order its strokes are drawn.
#[derive(Default)]
pub struct Schedule {
    pub jobs: Vec<Job>,
    /// Each tile of each job: its column and row (in the high half), its
    /// first entry and how many, and what `draw.wgsl`'s `Tile` says of its
    /// passes.
    pub tiles: Vec<[u32; 4]>,
    /// Each entry's stroke, first dab and how many, and nothing.
    pub entries: Vec<[u32; 4]>,
    /// Whether any tile's ink waits for a later job.
    pub waits: bool,
}

/// The tile has ink of its first pass already, waiting.
pub const CONTINUES: u32 = 1;
/// The tile's last pass ends here: its ink goes on the page.
pub const CLOSES: u32 = 2;
/// Where the tile's first pass's number starts.
pub const PASS_SHIFT: u32 = 2;

/// The passes of what's scheduled: all those before `closed` end there.
/// Tiles whose ink is waiting from before (`waiting`, one a tile) have it of
/// pass `first`, and so does everything count from it.
pub struct Passes<'a> {
    pub waiting: &'a mut [bool],
    pub first: u32,
    pub closed: u32,
}

/// Schedule `ready`'s entries, in so many brushes, on a render `across`
/// tiles wide.
pub fn schedule(ready: &[Ready], starts: &[Start], rows: &[Row], brushes: u32, passes: Passes, across: u32) -> Schedule {
    let Passes { waiting, first, closed } = passes;
    // A step, a brush, and a tile for it.
    type Run = (u32, u32, [u32; 4]);
    let banded: Vec<(Vec<[u32; 4]>, Vec<Run>)> = waiting.par_chunks_mut((across * BAND) as usize).enumerate().map(|(band, waiting)| {
        let place = |tile: u32| (((tile >> 16) - band as u32 * BAND) * across + (tile & 0xffff)) as usize;
        // Sorted by tile, each tile's in the order they were.
        let mut ends = vec![0u32; waiting.len() + 1];
        for entry in ready.iter().flat_map(|r| &r.entries[band]) {
            ends[place(entry.tile) + 1] += 1;
        }
        for i in 1..ends.len() {
            ends[i] += ends[i - 1];
        }
        let mut entries = vec![[0; 4]; ends[waiting.len()] as usize];
        for (r, start) in ready.iter().zip(starts) {
            for entry in &r.entries[band] {
                let at = &mut ends[place(entry.tile)];
                let stroke = entry.stroke + start.row;
                entries[*at as usize] = [stroke, entry.first + start.dabs[rows[stroke as usize].brush as usize], entry.count, 0];
                *at += 1;
            }
        }
        // (Filling them moved each start on to its end.)
        let mut runs = Vec::new();
        let mut at = 0;
        for (i, waiting) in waiting.iter_mut().enumerate() {
            let end = ends[i] as usize;
            let mut ink = waiting.then_some(first);
            if at == end && !ink.is_some_and(|pass| pass < closed) {
                continue;
            }
            let row = |at: usize| &rows[entries[at][0] as usize];
            let tile = i as u32 % across | (i as u32 / across + band as u32 * BAND) << 16;
            for step in 0.. {
                let start = at;
                let brush = if at < end { row(at).brush } else { brushes };
                let opening = ink.unwrap_or_else(|| row(at).pass);
                let mut pass = opening;
                while at < end && row(at).brush == brush {
                    pass = row(at).pass;
                    at += 1;
                }
                let closes = if at < end { row(at).pass != pass } else { pass < closed };
                let flags = if ink.is_some() { CONTINUES } else { 0 } | if closes { CLOSES } else { 0 };
                runs.push((step, brush, [tile, start as u32, (at - start) as u32, flags | (opening - first) << PASS_SHIFT]));
                ink = (!closes).then_some(pass);
                if at == end {
                    break;
                }
            }
            *waiting = ink.is_some();
        }
        (entries, runs)
    }).collect();

    // The runs by step, then by brush, and those with none.
    let brushes = brushes + 1;
    let steps = banded.iter().flat_map(|(_, runs)| runs).map(|(step, _, _)| step + 1).max().unwrap_or(0);
    let mut next = vec![0u32; (steps * brushes) as usize];
    for (step, brush, _) in banded.iter().flat_map(|(_, runs)| runs) {
        next[(step * brushes + brush) as usize] += 1;
    }
    let mut made = Schedule::default();
    let mut total = 0;
    for (i, tiles) in next.iter_mut().enumerate() {
        if *tiles > 0 {
            made.jobs.push(Job { brush: i as u32 % brushes, first: total, tiles: *tiles });
        }
        total += std::mem::replace(tiles, total);
    }
    made.tiles = vec![[0; 4]; total as usize];
    made.entries.reserve(banded.iter().map(|(entries, _)| entries.len()).sum());
    for (entries, runs) in banded {
        let start = made.entries.len() as u32;
        for (step, brush, [tile, first, count, flags]) in runs {
            let at = &mut next[(step * brushes + brush) as usize];
            made.tiles[*at as usize] = [tile, first + start, count, flags];
            made.waits |= flags & CLOSES == 0;
            *at += 1;
        }
        made.entries.extend(entries);
    }
    made
}

#[cfg(test)]
mod tests {
    use rand::{rngs::StdRng, Rng, SeedableRng};

    use super::*;
    use crate::journal::tiles::dabs::{Entry, Share};

    /// What `draw.wgsl` does with a tile's ink, with the strokes it draws
    /// for pixels: the pass whose ink is waiting, and those on the page.
    #[derive(Clone, Default)]
    struct Drawn {
        waiting: Option<(u32, Vec<u32>)>,
        page: Vec<(u32, Vec<u32>)>,
    }

    #[test]
    fn tiles_draw_their_strokes_in_order_and_lay_each_pass_when_it_ends() {
        let (across, down, brushes, passes) = (5, 9, 3, 6);
        for seed in 0..60 {
            let mut rng = StdRng::seed_from_u64(seed);
            // Strokes: a brush, a pass, and the tiles each reaches.
            let mut strokes: Vec<(u32, u32, Vec<u32>)> = (0..40).map(|_| {
                let tiles = (0..across * down).filter(|_| rng.random_bool(0.15)).collect();
                (rng.random_range(0..brushes), rng.random_range(0..passes), tiles)
            }).collect();
            strokes.sort_by_key(|(_, pass, _)| *pass);
            let mut tiles = vec![Drawn::default(); (across * down) as usize];
            let mut waiting = vec![false; tiles.len()];
            let (mut done, mut first) = (0, 0);
            while done < strokes.len() || first < passes {
                // Some at a time, in a few parts; sometimes none.
                let batch = &strokes[done..(done + rng.random_range(0..12)).min(strokes.len())];
                let ready: Vec<Ready> = batch.chunks(4).map(|strokes| {
                    let mut ready = Ready { rows: Vec::new(), shares: vec![Share::default(); brushes as usize], entries: vec![Vec::new(); down.div_ceil(BAND) as usize], points: Vec::new() };
                    for (row, (brush, pass, tiles)) in strokes.iter().enumerate() {
                        ready.rows.push(Row { brush: *brush, pass: *pass, uniforms: 0, wash: 1.0, build: 0.0 });
                        let share = &mut ready.shares[*brush as usize];
                        for tile in tiles {
                            let (x, y) = (tile % across, tile / across);
                            ready.entries[(y / BAND) as usize].push(Entry { tile: x | y << 16, stroke: row as u32, first: share.dabs, count: 1 });
                        }
                        share.dabs += 1;
                    }
                    ready
                }).collect();
                let starts = Start::of_each(&ready);
                let rows: Vec<Row> = ready.iter().flat_map(|r| r.rows.clone()).collect();
                let closed = strokes.get(done + batch.len()).map_or(passes, |(_, pass, _)| *pass);
                let schedule = schedule(&ready, &starts, &rows, brushes, Passes { waiting: &mut waiting, first, closed }, across);
                let mut left = false;
                for job in &schedule.jobs {
                    let mut seen = Vec::new();
                    for [at, from, count, flags] in &schedule.tiles[job.first as usize..][..job.tiles as usize] {
                        assert!(!seen.contains(at), "a tile twice in a job");
                        seen.push(*at);
                        let tile = &mut tiles[((at >> 16) * across + (at & 0xffff)) as usize];
                        let mut pass = first + (flags >> PASS_SHIFT);
                        let mut ink = match tile.waiting.take() {
                            Some((of, ink)) => {
                                assert!(flags & CONTINUES != 0 && of == pass, "ink left waiting");
                                ink
                            }
                            None => {
                                assert!(flags & CONTINUES == 0, "no ink to go on from");
                                Vec::new()
                            }
                        };
                        for [stroke, dab, dabs, _] in &schedule.entries[*from as usize..][..*count as usize] {
                            let row = &rows[*stroke as usize];
                            assert_eq!((row.brush, *dabs), (job.brush, 1));
                            assert_eq!(*dab, rows[..*stroke as usize].iter().filter(|r| r.brush == row.brush).count() as u32, "another's dab");
                            if row.pass != pass {
                                tile.page.push((pass, std::mem::take(&mut ink)));
                                pass = row.pass;
                            }
                            ink.push(done as u32 + stroke);
                        }
                        if flags & CLOSES != 0 {
                            tile.page.push((pass, ink));
                        } else {
                            tile.waiting = Some((pass, ink));
                            left = true;
                        }
                    }
                }
                assert_eq!(schedule.waits, left);
                assert!(tiles.iter().zip(&waiting).all(|(tile, waits)| tile.waiting.is_some() == *waits));
                assert!(tiles.iter().flat_map(|tile| &tile.waiting).all(|(pass, _)| *pass == closed), "a pass that ended is waiting");
                done += batch.len();
                first = closed;
            }
            for (i, tile) in tiles.iter().enumerate() {
                let mut expected: Vec<(u32, Vec<u32>)> = Vec::new();
                for (n, (_, pass, _)) in strokes.iter().enumerate().filter(|(_, (_, _, on))| on.contains(&(i as u32))) {
                    match expected.last_mut() {
                        Some((of, strokes)) if of == pass => strokes.push(n as u32),
                        _ => expected.push((*pass, vec![n as u32])),
                    }
                }
                assert_eq!(tile.page, expected, "tile {i}, seed {seed}");
            }
        }
    }
}
