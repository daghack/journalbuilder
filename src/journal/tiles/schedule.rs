//! What each tile of a render has to draw, in order, sorted into jobs for
//! the GPU: a job draws with one brush, on any number of tiles.
//!
//! A stroke that goes by the ink under it (`Law::reads`) has to wait for
//! those before it on every tile it goes by, and they for it. So jobs come
//! in turns: a turn has jobs for any strokes that only lay ink, then one of
//! each brush for strokes that go by it, none of them on a tile another's
//! on, which first look at what's there and then draw.

use std::collections::BTreeMap;

use rayon::prelude::*;

use super::brush::Law;
use super::dabs::{Ready, Row};
use super::runs::Run as DabRun;
use super::{BAND, TILE};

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
    /// Whether it only looks at the ink there is, for the job after it to
    /// draw by.
    pub looks: bool,
    /// Its tiles, among the schedule's (or for a wet brush looking, its
    /// dabs).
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
    /// passes. Then each dab a wet brush looks for: where what it finds
    /// goes, its stroke's first run, the run it's in, and which of that it
    /// is, with its stroke above that.
    pub tiles: Vec<[u32; 4]>,
    /// Each entry's stroke, first dab and how many, and for a wet brush's,
    /// where what the stroke's dabs find starts.
    pub entries: Vec<[u32; 4]>,
    /// Whether any tile's ink waits for a later job.
    pub waits: bool,
    /// How many words those that look at the ink leave for the job after.
    pub found: u32,
}

/// The tile has ink of its first pass already, waiting.
pub const CONTINUES: u32 = 1;
/// The tile's last pass ends here: its ink goes on the page.
pub const CLOSES: u32 = 2;
/// And there's to be none left where it was waiting.
pub const CLEARS: u32 = 4;
/// Where the tile's first pass's number starts.
pub const PASS_SHIFT: u32 = 3;

/// The passes of what's scheduled: all those before `closed` end there.
/// Tiles whose ink is waiting from before (`waiting`, one a tile) have it of
/// pass `first`, and so does everything count from it.
pub struct Passes<'a> {
    pub waiting: &'a mut [bool],
    pub first: u32,
    pub closed: u32,
    /// Whether any strokes on the canvas go by the ink that's waiting, so
    /// there has to be none where there's none.
    pub clears: bool,
}

/// No turn: a stroke that only lays ink.
const ANY: u32 = u32::MAX;

/// Schedule `ready`'s entries, of `rows`, in brushes that do what `laws`
/// say, on a render `across` tiles wide.
pub fn schedule(ready: &[Ready], starts: &[Start], rows: &[Row], laws: &[Law], passes: Passes, across: u32) -> Schedule {
    let Passes { waiting, first, closed, clears } = passes;
    let brushes = laws.len() as u32;
    // The turn of each stroke that goes by what's there: the first after
    // all those before it on its tiles. And for each turn, the dabs of each
    // wet brush that are to look, how many they are, and where what each
    // stroke's find goes, after those of the same turn before it.
    let mut turns = vec![ANY; rows.len()];
    let mut slots = vec![0; rows.len()];
    let mut looked: BTreeMap<(u32, u32), (Vec<[u32; 4]>, u32)> = BTreeMap::new();
    let mut next = vec![0; if ready.iter().any(|r| !r.readers.is_empty()) { waiting.len() } else { 0 }];
    let readers = || ready.iter().zip(starts).flat_map(|(r, start)| r.readers.iter().map(move |reader| (r, start, reader)));
    for (r, start, reader) in readers() {
        let places = || reader.tiles.iter().map(|tile| ((tile >> 16) * across + (tile & 0xffff)) as usize);
        let turn = places().map(|tile| next[tile]).max().unwrap_or(0);
        places().for_each(|tile| next[tile] = turn + 1);
        let stroke = reader.row + start.row;
        turns[stroke as usize] = turn;
        let brush = rows[stroke as usize].brush;
        if let Law::Wet { .. } = laws[brush as usize] {
            let (dabs, room) = looked.entry((turn, brush)).or_default();
            let slot = std::mem::replace(room, *room + reader.dabs);
            slots[stroke as usize] = slot;
            let before = start.dabs[brush as usize];
            for (i, run) in r.shares[brush as usize].records.chunks_exact(size_of::<DabRun>()).enumerate().skip(reader.first as usize).take(reader.runs as usize) {
                let run: DabRun = bytemuck::pod_read_unaligned(run);
                dabs.extend((0..run.count).map(|dab| [slot + run.first + dab, reader.first + before, i as u32 + before, dab | stroke << 8]));
            }
        }
    }

    // A turn, a step of it or none for one that looks, a brush, and a tile
    // for it.
    type Run = (u32, Option<u32>, u32, [u32; 4]);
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
                entries[*at as usize] = [stroke, entry.first + start.dabs[rows[stroke as usize].brush as usize], entry.count, slots[stroke as usize]];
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
            let turn_of = |at: usize| turns[entries[at][0] as usize];
            let tile = i as u32 % across | (i as u32 / across + band as u32 * BAND) << 16;
            let (mut turn, mut step) = (0, 0);
            loop {
                let start = at;
                let looks = at < end && turn_of(at) != ANY;
                // What it looks at is to be its own pass's.
                let looks = looks && ink.is_none_or(|pass| pass == row(at).pass);
                let ends_first = !looks && at < end && turn_of(at) != ANY;
                let brush = if at < end && !ends_first { row(at).brush } else { brushes };
                let opening = ink.unwrap_or_else(|| row(at).pass);
                let mut pass = opening;
                while at < end && row(at).brush == brush && if looks { entries[at][0] == entries[start][0] } else { turn_of(at) == ANY } {
                    pass = row(at).pass;
                    at += 1;
                }
                let closes = if at < end { row(at).pass != pass } else { pass < closed };
                let flags = [(ink.is_some(), CONTINUES), (closes, CLOSES), (closes && ink.is_some() && clears, CLEARS)].iter().map(|(on, flag)| *on as u32 * flag).sum::<u32>();
                let made = [tile, start as u32, (at - start) as u32, flags | (opening - first) << PASS_SHIFT];
                if looks {
                    runs.push((turn_of(start), None, brush, made));
                    (turn, step) = (turn_of(start) + 1, 0);
                } else {
                    runs.push((turn, Some(step), brush, made));
                    step += 1;
                }
                ink = (!closes).then_some(pass);
                if at == end {
                    break;
                }
            }
            *waiting = ink.is_some();
        }
        (entries, runs)
    }).collect();

    // How many steps each turn has, and where they start among all, with
    // one more for what looks.
    let mut steps: Vec<u32> = Vec::new();
    for (turn, step, ..) in banded.iter().flat_map(|(_, runs)| runs) {
        let turn = *turn as usize;
        if steps.len() <= turn {
            steps.resize(turn + 1, 0);
        }
        steps[turn] = steps[turn].max(step.map_or(0, |step| step + 1));
    }
    let mut all = 0;
    let begins: Vec<u32> = steps.iter().map(|steps| {
        all += steps + 1;
        all - steps - 1
    }).collect();
    let places = brushes + 1;
    let place = |turn: u32, step: Option<u32>, brush: u32| ((begins[turn as usize] + step.unwrap_or(steps[turn as usize])) * places + brush) as usize;
    let mut next = vec![0u32; (all * places) as usize];
    for (turn, step, brush, _) in banded.iter().flat_map(|(_, runs)| runs) {
        next[place(*turn, *step, *brush)] += 1;
    }
    let mut made = Schedule::default();
    let total: u32 = next.iter().sum();

    let (mut at, mut after) = (0, total);
    for (turn, steps) in steps.iter().enumerate() {
        for (step, brush) in (0..=*steps).flat_map(|step| (0..places).map(move |brush| (step, brush))) {
            let tiles = &mut next[place(turn as u32, Some(step), brush)];
            let job = Job { brush, looks: false, first: at, tiles: *tiles };
            at += std::mem::replace(tiles, at);
            if job.tiles == 0 {
                continue;
            }
            if step == *steps {
                let look = match looked.get(&(turn as u32, brush)) {
                    Some((dabs, room)) => {
                        made.found = made.found.max(room * 2);
                        let (first, dabs) = (after, dabs.len() as u32);
                        after += dabs;
                        Job { first, tiles: dabs, ..job }
                    }
                    None => {
                        made.found = made.found.max(job.tiles * TILE * TILE);
                        job
                    }
                };
                made.jobs.push(Job { looks: true, ..look });
            }
            made.jobs.push(job);
        }
    }
    made.tiles = vec![[0; 4]; total as usize];
    made.tiles.extend(looked.into_values().flat_map(|(dabs, _)| dabs));
    made.entries.reserve(banded.iter().map(|(entries, _)| entries.len()).sum());
    for (entries, runs) in banded {
        let start = made.entries.len() as u32;
        for (turn, step, brush, [tile, first, count, flags]) in runs {
            let at = &mut next[place(turn, step, brush)];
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
    use crate::journal::tiles::dabs::{Entry, Reader, Share};

    /// What the shaders do with a tile's ink, with the strokes they draw for
    /// pixels: the pass whose ink is waiting, what's there where it waits,
    /// and what's on the page.
    #[derive(Clone, Default)]
    struct Drawn {
        waits: Option<u32>,
        there: Vec<u32>,
        page: Vec<(u32, Vec<u32>)>,
    }

    /// The strokes of each pass on a tile, of those up to `end`.
    fn expected(strokes: &[(u32, u32, Vec<u32>)], end: usize, tile: u32) -> Vec<(u32, Vec<u32>)> {
        let mut expected: Vec<(u32, Vec<u32>)> = Vec::new();
        for (n, (_, pass, _)) in strokes[..end].iter().enumerate().filter(|(_, (_, _, on))| on.contains(&tile)) {
            match expected.last_mut() {
                Some((of, strokes)) if of == pass => strokes.push(n as u32),
                _ => expected.push((*pass, vec![n as u32])),
            }
        }
        expected
    }

    fn draw_in_order(laws: &[Law], seed: u64) {
        let (across, down, passes, brushes) = (5, 9, 6, laws.len() as u32);
        let mut rng = StdRng::seed_from_u64(seed);
        // Strokes: a brush, a pass, and the tiles each reaches.
        let mut strokes: Vec<(u32, u32, Vec<u32>)> = (0..40).map(|_| {
            let much = if rng.random_bool(0.5) { 0.15 } else { 0.04 };
            let tiles = (0..across * down).filter(|_| rng.random_bool(much)).collect();
            (rng.random_range(0..brushes), rng.random_range(0..passes), tiles)
        }).collect();
        strokes.sort_by_key(|(_, pass, _)| *pass);
        let clears = laws.iter().any(Law::reads);
        let mut tiles = vec![Drawn::default(); (across * down) as usize];
        let mut waiting = vec![false; tiles.len()];
        let (mut done, mut first) = (0, 0);
        while done < strokes.len() || first < passes {
            // Some at a time, in a few parts; sometimes none.
            let batch = &strokes[done..(done + rng.random_range(0..12)).min(strokes.len())];
            let ready: Vec<Ready> = batch.chunks(4).map(|strokes| {
                let mut ready = Ready { rows: Vec::new(), shares: vec![Share::default(); brushes as usize], entries: vec![Vec::new(); down.div_ceil(BAND) as usize], points: Vec::new(), readers: Vec::new() };
                for (row, (brush, pass, tiles)) in strokes.iter().enumerate() {
                    ready.rows.push(Row { brush: *brush, pass: *pass, uniforms: 0, laid: [0.0; 2] });
                    let share = &mut ready.shares[*brush as usize];
                    let tiles: Vec<u32> = tiles.iter().map(|tile| tile % across | (tile / across) << 16).collect();
                    for tile in &tiles {
                        ready.entries[((tile >> 16) / BAND) as usize].push(Entry { tile: *tile, stroke: row as u32, first: share.dabs, count: 1 });
                    }
                    if laws[*brush as usize].reads() && !tiles.is_empty() {
                        ready.readers.push(Reader { row: row as u32, first: share.dabs, runs: 1, dabs: 3, tiles });
                    }
                    share.records.extend_from_slice(bytemuck::bytes_of(&DabRun { count: 3, ..bytemuck::Zeroable::zeroed() }));
                    share.dabs += 1;
                }
                ready
            }).collect();
            let starts = Start::of_each(&ready);
            let rows: Vec<Row> = ready.iter().flat_map(|r| r.rows.clone()).collect();
            let closed = strokes.get(done + batch.len()).map_or(passes, |(_, pass, _)| *pass);
            let schedule = schedule(&ready, &starts, &rows, laws, Passes { waiting: &mut waiting, first, closed, clears }, across);
            let mut left = false;
            // The strokes looked for by the last job, if that did.
            let mut looked: Vec<u32> = Vec::new();
            let mut slots: BTreeMap<u32, u32> = BTreeMap::new();
            for job in &schedule.jobs {
                let of_job = &schedule.tiles[job.first as usize..][..job.tiles as usize];
                if job.looks {
                    let wet = matches!(laws[job.brush as usize], Law::Wet { .. });
                    looked = if wet { of_job.iter().map(|[.., stroke]| *stroke >> 8).collect() } else { of_job.iter().map(|[_, entry, ..]| schedule.entries[*entry as usize][0]).collect() };
                    looked.sort();
                    if wet {
                        // Every dab of each, with room for all that's found.
                        assert!(looked.chunk_by(|a, b| a == b).all(|dabs| dabs.len() == 3));
                        let mut room: Vec<u32> = of_job.iter().map(|[slot, ..]| *slot).collect();
                        room.sort();
                        assert!(room.iter().enumerate().all(|(i, at)| *at == i as u32) && schedule.found >= room.len() as u32 * 2);
                        assert!(of_job.iter().all(|[_, first, run, _]| first == run));
                        slots = of_job.iter().rev().map(|[slot, _, _, dab]| (dab >> 8, *slot)).collect();
                    } else {
                        assert!(schedule.found >= job.tiles * TILE * TILE);
                    }
                    looked.dedup();
                    // What's under them is all that's before them.
                    for stroke in &looked {
                        let n = done + *stroke as usize;
                        let (_, pass, on) = &strokes[n];
                        for tile in on {
                            let before = expected(&strokes, n, *tile).pop().filter(|(of, _)| of == pass).map_or(Vec::new(), |(_, strokes)| strokes);
                            assert_eq!(tiles[*tile as usize].there, before, "stroke {n} finds what isn't there on {tile}");
                        }
                    }
                    continue;
                }
                let mut seen = Vec::new();
                let mut drew: Vec<u32> = Vec::new();
                for [at, from, count, flags] in of_job {
                    assert!(!seen.contains(at), "a tile twice in a job");
                    seen.push(*at);
                    let tile = &mut tiles[((at >> 16) * across + (at & 0xffff)) as usize];
                    let mut pass = first + (flags >> PASS_SHIFT);
                    let continues = flags & CONTINUES != 0;
                    assert_eq!(tile.waits.take(), continues.then_some(pass), "ink left waiting, or none to go on from");
                    let mut ink = if continues { tile.there.clone() } else { Vec::new() };
                    for [stroke, dab, dabs, slot] in &schedule.entries[*from as usize..][..*count as usize] {
                        let row = &rows[*stroke as usize];
                        assert_eq!((row.brush, *dabs), (job.brush, 1));
                        assert!(slots.get(stroke).is_none_or(|found| found == slot), "goes by another's");
                        assert_eq!(*dab, rows[..*stroke as usize].iter().filter(|r| r.brush == row.brush).count() as u32, "another's dab");
                        if row.pass != pass {
                            tile.page.push((pass, std::mem::take(&mut ink)));
                            pass = row.pass;
                        }
                        ink.push(done as u32 + stroke);
                        drew.push(*stroke);
                    }
                    if flags & CLOSES != 0 {
                        tile.page.push((pass, ink));
                        if flags & CLEARS != 0 {
                            tile.there.clear();
                        }
                    } else {
                        (tile.waits, tile.there) = (Some(pass), ink);
                        left = true;
                    }
                }
                drew.sort();
                drew.dedup();
                if laws.get(job.brush as usize).is_some_and(Law::reads) {
                    assert_eq!(drew, std::mem::take(&mut looked), "drawn without looking first");
                }
            }
            assert_eq!(schedule.waits, left);
            assert!(tiles.iter().zip(&waiting).all(|(tile, waits)| tile.waits.is_some() == *waits));
            assert!(tiles.iter().flat_map(|tile| tile.waits).all(|pass| pass == closed), "a pass that ended is waiting");
            done += batch.len();
            first = closed;
        }
        for (i, tile) in tiles.iter().enumerate() {
            assert_eq!(tile.page, expected(&strokes, strokes.len(), i as u32), "tile {i}, seed {seed}");
        }
    }

    #[test]
    fn tiles_draw_their_strokes_in_order_and_lay_each_pass_when_it_ends() {
        let paint = Law::Paint { buildup: 0.5 };
        for seed in 0..60 {
            draw_in_order(&[paint; 3], seed);
        }
    }

    #[test]
    fn strokes_that_go_by_the_ink_look_at_all_before_them() {
        let paint = Law::Paint { buildup: 0.5 };
        let (wet, warp) = (Law::Wet { deposit: 0.25, pickup: 0.8 }, Law::Warp { strength: 0.5, softness: 0.5 });
        for seed in 0..60 {
            draw_in_order(&[paint, wet, paint, warp], seed);
            draw_in_order(&[wet], seed);
            draw_in_order(&[warp, wet, wet], seed);
        }
    }
}
