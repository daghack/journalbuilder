// Dabs in runs, as `runs::Run` has them.

struct Run {
    at: vec2<f32>,
    step: vec2<f32>,
    radius: f32,
    grows: f32,
    pressure: f32,
    presses: f32,
    first: u32,
    count: u32,
    seed: u32,
    size: f32,
};

@group(1) @binding(0) var<storage, read> runs: array<Run>;
