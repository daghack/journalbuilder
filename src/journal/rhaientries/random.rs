//! Seeded random numbers for rhai scripts.
//!
//! Each engine owns one generator, starting from a fixed seed, so a journal
//! renders the same way every run unless it reseeds:
//!
//! ```rhai
//! seed(1043);
//! let jitter = random_range(-0.5, 0.5);   // float in [-0.5, 0.5)
//! let pick = random_range(0, 4);           // integer in 0..4
//! let size = random_range(1.5, 6);        // float, if either end is
//! if random() < 0.25 { ... }               // float in [0, 1)
//! ```
//!
//! Native helpers that make random choices in building paths and values
//! (hatching, distributions, glyphs) draw from the same generator, so
//! `seed` fixes those too.
//!
//! A canvas draws on a stream of its own: its strokes' wobble and colour,
//! and everything a call that makes it chooses (a text call's glyphs and
//! their places, a layout's pages). Each stream is seeded by the last
//! `seed` and how many streams were given out since, not by the
//! generator's numbers, so what's drawn on one canvas leaves the others
//! as they are; only making a canvas earlier moves the ones after it.

use rand::rngs::StdRng;
use rand::{Rng, RngCore, SeedableRng};
use rhai::Engine;
use std::cell::RefCell;
use std::rc::Rc;

/// The seed every engine starts from.
pub const DEFAULT_SEED: u64 = 0;

use super::RhaiResult;

/// An engine's generator, shared between the script functions and the
/// native helpers, and where canvases' streams come from.
#[derive(Clone, Debug)]
pub struct Generator {
    rng: StdRng,
    /// The seed it last started from, and how many streams it's given out
    /// since.
    seed: u64,
    streams: u64,
}

impl Generator {
    pub fn new(seed: u64) -> Self {
        Generator { rng: StdRng::seed_from_u64(seed), seed, streams: 0 }
    }
    /// A stream for a new canvas (or a call that makes canvases), the
    /// next from the last seed.
    pub fn stream(&mut self) -> StdRng {
        let n = self.streams;
        self.streams += 1;
        StdRng::seed_from_u64(stream_seed(self.seed, n))
    }
}

impl RngCore for Generator {
    fn next_u32(&mut self) -> u32 {
        self.rng.next_u32()
    }
    fn next_u64(&mut self) -> u64 {
        self.rng.next_u64()
    }
    fn fill_bytes(&mut self, dst: &mut [u8]) {
        self.rng.fill_bytes(dst)
    }
}

/// A stream of its own split off `stream`, for a copy of a canvas or one
/// of the canvases a call makes: it moves `stream` on, so each split is
/// different.
pub fn split(stream: &mut StdRng) -> StdRng {
    StdRng::seed_from_u64(stream.next_u64())
}

/// Stream `n` from `seed`'s seed: splitmix64's mix of the two, so nearby
/// seeds and counts give unrelated streams, none the generator's own.
fn stream_seed(seed: u64, n: u64) -> u64 {
    let mix = |mut z: u64| {
        z = (z ^ (z >> 30)).wrapping_mul(0xbf58_476d_1ce4_e5b9);
        z = (z ^ (z >> 27)).wrapping_mul(0x94d0_49bb_1331_11eb);
        z ^ (z >> 31)
    };
    mix(mix(seed ^ 0x6a09_e667_f3bc_c908).wrapping_add(n.wrapping_add(1).wrapping_mul(0x9e37_79b9_7f4a_7c15)))
}

/// An engine's generator, shared between the script functions and the
/// native helpers.
pub type SharedRng = Rc<RefCell<Generator>>;

/// Register the random functions, returning the generator they share.
pub fn register(engine: &mut Engine) -> SharedRng {
    let rng = Rc::new(RefCell::new(Generator::new(DEFAULT_SEED)));

    // The generator starts again from the seed, and so do canvases' streams.
    let r = rng.clone();
    engine.register_fn("seed", move |seed: i64| {
        *r.borrow_mut() = Generator::new(seed as u64);
    });

    let r = rng.clone();
    engine.register_fn("random", move || -> f64 { r.borrow_mut().random::<f64>() });

    let r = rng.clone();
    engine.register_fn("random_range", move |low: i64, high: i64| -> RhaiResult<i64> {
        if low >= high {
            return Err(format!("random_range: empty range {}..{}; the low end must be below the high end", low, high).into());
        }
        Ok(r.borrow_mut().random_range(low..high))
    });

    let r = rng.clone();
    let float_range = move |low: f64, high: f64| -> RhaiResult<f64> {
        if !(low < high) {
            return Err(format!("random_range: empty range {}..{}; the low end must be below the high end", low, high).into());
        }
        Ok(r.borrow_mut().random_range(low..high))
    };
    // A float if either end is.
    let f = float_range.clone();
    engine.register_fn("random_range", move |low: f64, high: i64| f(low, high as f64));
    let f = float_range.clone();
    engine.register_fn("random_range", move |low: i64, high: f64| f(low as f64, high));
    engine.register_fn("random_range", float_range);

    rng
}

#[cfg(test)]
mod tests {
    use super::*;
    use rhai::Array;

    fn engine() -> Engine {
        let mut engine = Engine::new();
        register(&mut engine);
        engine
    }

    fn sequence(engine: &Engine, script: &str) -> Vec<f64> {
        engine.eval::<Array>(script).expect("script should run")
            .into_iter().map(|v| v.as_float().or_else(|_| v.as_int().map(|i| i as f64)).unwrap()).collect()
    }

    const DRAW: &str = "[random(), random_range(0, 1000), random_range(-1.0, 1.0)]";

    #[test]
    fn same_seed_gives_the_same_sequence() {
        let a = sequence(&engine(), &format!("seed(7); {}", DRAW));
        let b = sequence(&engine(), &format!("seed(7); {}", DRAW));
        assert_eq!(a, b);
        let c = sequence(&engine(), &format!("seed(8); {}", DRAW));
        assert_ne!(a, c);
    }

    #[test]
    fn streams_count_from_the_seed() {
        let mut a = Generator::new(7);
        let first = a.stream().next_u64();
        // The generator's own numbers don't move the streams on.
        let mut b = Generator::new(7);
        b.next_u64();
        assert_eq!(b.stream().next_u64(), first);
        let second = b.stream().next_u64();
        assert_ne!(second, first);
        assert_ne!(Generator::new(8).stream().next_u64(), first);
        // Nor do streams move the generator on.
        let mut c = Generator::new(7);
        c.stream();
        assert_eq!(c.next_u64(), StdRng::seed_from_u64(7).next_u64());
        let mut stream = Generator::new(7).stream();
        assert_ne!(split(&mut stream).next_u64(), split(&mut stream).next_u64());
    }

    #[test]
    fn unseeded_engines_are_reproducible_too() {
        assert_eq!(sequence(&engine(), DRAW), sequence(&engine(), DRAW));
    }

    #[test]
    fn values_stay_in_range() {
        let script = r#"
            seed(1);
            let out = [];
            for i in 0..500 {
                let f = random(); let n = random_range(-3, 3); let x = random_range(2.0, 2.5);
                let m = random_range(1, 1.5); let k = random_range(0.5, 1);
                if f < 0.0 || f >= 1.0 || n < -3 || n >= 3 || x < 2.0 || x >= 2.5 { throw "out of range"; }
                if m < 1.0 || m >= 1.5 || k < 0.5 || k >= 1.0 || type_of(m) != "f64" { throw "mixed out of range"; }
                out.push(n);
            }
            out
        "#;
        let values = sequence(&engine(), script);
        // All six integers in -3..3 should turn up in 500 draws.
        for n in -3..3 {
            assert!(values.contains(&(n as f64)), "{} never drawn", n);
        }
    }

    #[test]
    fn empty_ranges_fail_at_their_line() {
        for script in ["let ok = 1;\nrandom_range(3, 3);", "let ok = 1;\nrandom_range(1.0, 0.5);"] {
            let err = engine().run(script).expect_err("empty range should fail").to_string();
            assert!(err.contains("empty range") && err.contains("line 2"), "{}", err);
        }
    }
}
