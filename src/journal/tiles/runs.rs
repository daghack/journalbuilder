//! A stroke's dabs in runs, for the brushes drawn the quick way (`quick`):
//! where each of many goes, how big it is and how hard it's pressed, in a
//! few numbers the GPU works them all out from.

/// The most dabs in a run.
const MOST: usize = 64;

/// How far off its place a run may put a dab, or its edge, in render pixels,
/// and how far off its pressure: for strokes that only lay ink, and for
/// those that go by what's under them, where strokes over strokes make more
/// of it.
const OFF: [f32; 4] = [0.03, 0.03, 0.03, 0.002];
const LESS_OFF: [f32; 4] = [0.003, 0.003, 0.003, 0.0002];

/// Dabs of a stroke, one after another, each as far on from the last as the
/// next is from it, or within a hair of it. (`quick.wgsl` has the same.)
#[repr(C)]
#[derive(Clone, Copy, Debug, Default, PartialEq, bytemuck::Pod, bytemuck::Zeroable)]
pub struct Run {
    /// Where the first is, and how far on each next one is.
    pub at: [f32; 2],
    pub step: [f32; 2],
    /// How big the first is and how much bigger each next one, and the same
    /// for its pressure.
    pub radius: f32,
    pub grows: f32,
    pub pressure: f32,
    pub presses: f32,
    /// The first's number along the stroke, and how many there are.
    pub first: u32,
    pub count: u32,
    /// The stroke's seed, and its brush's size as its graph takes it.
    pub seed: u32,
    pub size: f32,
}

impl Run {
    /// Where the last is.
    pub fn end(&self) -> [f32; 2] {
        let last = (self.count - 1) as f32;
        [self.at[0] + self.step[0] * last, self.at[1] + self.step[1] * last]
    }

    /// The radius of the biggest.
    pub fn widest(&self) -> f32 {
        self.radius.max(self.radius + self.grows * (self.count - 1) as f32)
    }
}

/// Puts a stroke's dabs into runs, as many into each as will go.
pub struct Packer {
    seed: u32,
    size: f32,
    off: [f32; 4],
    /// The run so far: its first dab (where it is, its radius and its
    /// pressure), that one's number, and how many there are.
    from: [f32; 4],
    first: u32,
    count: usize,
    /// The least and the most each may change by from a dab to the next for
    /// all of those so far to be near enough.
    least: [f32; 4],
    most: [f32; 4],
}

impl Packer {
    /// For a stroke of that seed, with a brush of that size, that goes by
    /// what's under it (`Law::reads`) or doesn't.
    pub fn new(seed: u32, size: f32, reads: bool) -> Packer {
        Packer { seed, size, off: if reads { LESS_OFF } else { OFF }, from: [0.0; 4], first: 0, count: 0, least: [0.0; 4], most: [0.0; 4] }
    }

    /// Add a stroke's next dab, number `dab`: where it is, its radius and its
    /// pressure. Gives back the run before it, if it starts another.
    pub fn add(&mut self, at: [f32; 4], dab: u32) -> Option<Run> {
        if self.count > 0 && self.count < MOST && self.first + self.count as u32 == dab {
            let over = OVER[self.count];
            let (mut least, mut most, mut fits) = (self.least, self.most, true);
            for i in 0..4 {
                let off = at[i] - self.from[i];
                least[i] = least[i].max((off - self.off[i]) * over);
                most[i] = most[i].min((off + self.off[i]) * over);
                fits &= least[i] <= most[i];
            }
            if fits {
                (self.least, self.most) = (least, most);
                self.count += 1;
                return None;
            }
        }
        let run = self.end();
        (self.from, self.first, self.count) = (at, dab, 1);
        (self.least, self.most) = ([f32::MIN; 4], [f32::MAX; 4]);
        run
    }

    /// The last run, if there's any of one.
    pub fn end(&mut self) -> Option<Run> {
        let count = std::mem::take(&mut self.count);
        if count == 0 {
            return None;
        }
        let step: [f32; 4] = if count == 1 { [0.0; 4] } else { std::array::from_fn(|i| (self.least[i] + self.most[i]) * 0.5) };
        let [x, y, radius, pressure] = self.from;
        Some(Run {
            at: [x, y],
            step: [step[0], step[1]],
            radius,
            grows: step[2],
            pressure,
            presses: step[3],
            first: self.first,
            count: count as u32,
            seed: self.seed,
            size: self.size,
        })
    }
}

/// One over each number of dabs a run can have.
const OVER: [f32; MOST] = {
    let mut over = [0.0; MOST];
    let mut i = 1;
    while i < MOST {
        over[i] = 1.0 / i as f32;
        i += 1;
    }
    over
};
