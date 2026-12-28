//! Glyph blocks: a few glyphs composed into one glyph, each squeezed into
//! its cell of a box, in a frame: as cartouches hold names, and as the
//! blocks of some scripts are built.

use std::collections::BTreeMap;
use std::rc::Rc;

use parry2d::math::Vec2;

use super::hatch::FillRule;
use super::path_ops::{region_within, GLYPH_TOLERANCE};
use super::paths::{PathCmd, StrokePath};
use super::symbol::{is_fill_part, Symbol, SymbolBase, SymbolType};

/// What a block's frame is.
#[derive(Clone, Copy, Debug, PartialEq)]
pub enum Frame {
    Round,
    Square,
    Oval,
    None,
}

impl Frame {
    pub const NAMES: [&'static str; 4] = ["round", "square", "oval", "none"];
    pub fn from_name(name: &str) -> Option<Frame> {
        match name {
            "round" => Some(Frame::Round),
            "square" => Some(Frame::Square),
            "oval" => Some(Frame::Oval),
            "none" => Some(Frame::None),
            _ => None,
        }
    }
}

/// How a block is put together.
#[derive(Clone, Debug)]
pub struct BlockSettings {
    /// How many glyphs each row holds, top to bottom.
    pub rows: Vec<usize>,
    pub frame: Frame,
    /// A round frame's corners' radius, as a fraction of the block's
    /// shorter half.
    pub corner: f32,
    /// Room between the frame and the glyphs, and between glyphs, in glyph
    /// units (the block is 2 across, its longer way).
    pub inset: f32,
    pub gap: f32,
    /// Whether each glyph is stretched to fill its cell, or scaled evenly
    /// to fit in it.
    pub squeeze: bool,
    /// The block's width over its height.
    pub aspect: f32,
}

/// The rows `count` glyphs are set in, unless asked otherwise: one row
/// for two, a glyph over two for three, two rows of two for four, and so
/// on up to three rows of three.
pub fn default_rows(count: usize) -> Vec<usize> {
    match count {
        0 | 1 => vec![1],
        2 => vec![2],
        3 => vec![1, 2],
        4 => vec![2, 2],
        5 => vec![2, 3],
        6 => vec![3, 3],
        7 => vec![2, 3, 2],
        8 => vec![3, 2, 3],
        _ => vec![3, 3, 3],
    }
}

/// A glyph's placed parts' box, if it has any lines.
fn bounds(parts: &[(String, StrokePath)]) -> Option<(Vec2, Vec2)> {
    let mut points = parts.iter().flat_map(|(_, p)| p.flattened(0.01)).flat_map(|(line, _)| line);
    let first = points.next()?;
    Some(points.fold((first, first), |(lo, hi), p| (lo.min(p), hi.max(p))))
}

/// The frame round a block `hw` across and `hh` down each way of its middle.
fn frame_path(frame: Frame, hw: f32, hh: f32, corner: f32) -> Option<StrokePath> {
    match frame {
        Frame::None => None,
        Frame::Square => Some(StrokePath::rectangle(Vec2::ZERO, 2.0 * hw, 2.0 * hh)),
        Frame::Oval => {
            let k = 0.552_284_8;
            Some(StrokePath::new()
                .move_to(hw, 0.0)
                .cubic_curve_to(hw, k * hh, k * hw, hh, 0.0, hh)
                .cubic_curve_to(-k * hw, hh, -hw, k * hh, -hw, 0.0)
                .cubic_curve_to(-hw, -k * hh, -k * hw, -hh, 0.0, -hh)
                .cubic_curve_to(k * hw, -hh, hw, -k * hh, hw, 0.0)
                .close_path())
        }
        Frame::Round => {
            let r = corner.clamp(0.0, 1.0) * hw.min(hh);
            let mut cmds = vec![PathCmd::MoveTo(-hw + r, -hh), PathCmd::LineTo(hw - r, -hh)];
            let quarter = std::f32::consts::FRAC_PI_2;
            // Each corner's quarter round, clockwise from the top right.
            for (k, (cx, cy)) in [(hw - r, -hh + r), (hw - r, hh - r), (-hw + r, hh - r), (-hw + r, -hh + r)].into_iter().enumerate() {
                let from = -quarter + k as f32 * quarter;
                if r > 0.0 {
                    cmds.extend(StrokePath::arc(Vec2::new(cx, cy), r, from, from + quarter).commands().iter().skip(1).cloned());
                }
                let next = match k {
                    0 => Vec2::new(hw, hh - r),
                    1 => Vec2::new(-hw + r, hh),
                    2 => Vec2::new(-hw, -hh + r),
                    _ => Vec2::new(-hw + r, -hh),
                };
                cmds.push(PathCmd::LineTo(next.x, next.y));
            }
            cmds.push(PathCmd::ClosePath);
            Some(StrokePath::from_commands(cmds))
        }
    }
}

/// `glyphs` (none blank, as many as `s.rows` holds) composed into one
/// glyph: each placed in its cell, the frame round them its part
/// "frame", their own parts merged by name. It spans -1..1 its longer way,
/// as glyphs do, and is padded `padding`.
pub fn block(glyphs: &[Symbol], s: &BlockSettings, padding: f32) -> Symbol {
    let (hw, hh) = if s.aspect >= 1.0 { (1.0, 1.0 / s.aspect) } else { (s.aspect, 1.0) };
    let (x0, y0) = (-hw + s.inset, -hh + s.inset);
    let (inner_w, inner_h) = ((2.0 * (hw - s.inset)).max(0.01), (2.0 * (hh - s.inset)).max(0.01));
    let rows = s.rows.len() as f32;
    let row_h = ((inner_h - s.gap * (rows - 1.0)) / rows).max(0.01);
    let mut parts: BTreeMap<String, StrokePath> = BTreeMap::new();
    let mut next = glyphs.iter();
    for (r, &count) in s.rows.iter().enumerate() {
        let cell_w = ((inner_w - s.gap * (count as f32 - 1.0)) / count as f32).max(0.01);
        let top = y0 + r as f32 * (row_h + s.gap);
        for c in 0..count {
            let Some(glyph) = next.next() else { break };
            let left = x0 + c as f32 * (cell_w + s.gap);
            let placed = glyph.placed_parts();
            let Some((lo, hi)) = bounds(&placed) else { continue };
            let size = (hi - lo).max(Vec2::splat(1e-4));
            let (mut sx, mut sy) = (cell_w / size.x, row_h / size.y);
            if !s.squeeze {
                let even = sx.min(sy);
                (sx, sy) = (even, even);
            }
            // The glyph's middle to its cell's.
            let (from, to) = ((lo + hi) / 2.0, Vec2::new(left + cell_w / 2.0, top + row_h / 2.0));
            for (name, mut path) in placed {
                path.map_points(|p| Vec2::new(to.x + (p.x - from.x) * sx, to.y + (p.y - from.y) * sy));
                parts.entry(name).or_default().append(path);
            }
        }
    }
    if let Some(frame) = frame_path(s.frame, hw, hh, s.corner) {
        parts.entry("frame".into()).or_default().append(frame);
    }
    let mut path = StrokePath::new();
    let mut fills = StrokePath::new();
    for (name, part) in &parts {
        if is_fill_part(name) {
            fills.append(region_within(part, FillRule::Holes, GLYPH_TOLERANCE));
        } else {
            path.append(part.clone());
        }
    }
    let named: Vec<(String, StrokePath)> = if parts.len() == 1 && parts.contains_key("glyph") { Vec::new() } else { parts.into_iter().collect() };
    let base = SymbolBase::new(SymbolType::Pathed(path)).with_parts(named).with_fills(fills);
    Symbol::new_default_from_base_rc(Rc::new(base)).with_padding(padding)
}

#[cfg(test)]
mod tests {
    use super::*;

    fn glyph(path: StrokePath) -> Symbol {
        Symbol::new_default_from_base_rc(Rc::new(SymbolBase::new(SymbolType::Pathed(path))))
    }

    #[test]
    fn a_block_fits_its_glyphs_in_their_cells_inside_its_frame() {
        let tall = glyph(StrokePath::line(Vec2::new(0.0, -1.0), Vec2::new(0.0, 1.0)));
        let wide = glyph(StrokePath::rectangle(Vec2::ZERO, 2.0, 1.0));
        let ring = glyph(StrokePath::circle(Vec2::ZERO, 0.5));
        let settings = BlockSettings { rows: vec![1, 2], frame: Frame::Round, corner: 0.3, inset: 0.2, gap: 0.1, squeeze: true, aspect: 1.0 };
        let b = block(&[wide, tall, ring], &settings, 0.0);
        let parts = b.placed_parts();
        let names: Vec<&str> = parts.iter().map(|(n, _)| n.as_str()).collect();
        assert_eq!(names, ["frame", "glyph"]);
        // At scale 1 a glyph spans -0.5..0.5: the frame does, the glyphs
        // keep inside it by the inset (halved too).
        let (lo, hi) = bounds(&parts[0..1]).unwrap();
        assert!((lo.x + 0.5).abs() < 1e-3 && (hi.y - 0.5).abs() < 1e-3, "{:?} {:?}", lo, hi);
        let (lo, hi) = bounds(&parts[1..2]).unwrap();
        assert!((lo.x + 0.4).abs() < 1e-3 && (lo.y + 0.4).abs() < 1e-3 && (hi.x - 0.4).abs() < 1e-3 && (hi.y - 0.4).abs() < 1e-3, "{:?} {:?}", lo, hi);
    }

    #[test]
    fn a_block_keeps_the_curves_of_parts_laid_flat() {
        // A disc filling its block, set at 1000: its outline is 500 from
        // its middle, halfway along each of its lines too.
        let k = 0.5523;
        let disc = StrokePath::new().move_to(1.0, 0.0)
            .cubic_curve_to(1.0, k, k, 1.0, 0.0, 1.0).cubic_curve_to(-k, 1.0, -1.0, k, -1.0, 0.0)
            .cubic_curve_to(-1.0, -k, -k, -1.0, 0.0, -1.0).cubic_curve_to(k, -1.0, 1.0, -k, 1.0, 0.0).close_path();
        let glyph = Symbol::new_default_from_base_rc(Rc::new(SymbolBase::new(SymbolType::Pathed(StrokePath::new())).with_parts(vec![("fill".to_string(), disc)])));
        let settings = BlockSettings { rows: vec![1], frame: Frame::None, corner: 0.0, inset: 0.0, gap: 0.0, squeeze: false, aspect: 1.0 };
        let mut b = block(&[glyph], &settings, 0.0);
        b.set_scale(1000.0);
        let ring = b.placed_fills().unwrap().flattened(0.1).remove(0).0;
        for (a, b) in ring.iter().zip(ring.iter().cycle().skip(1)) {
            let out = ((*a + *b) / 2.0).length();
            assert!((out - 500.0).abs() < 0.25, "{} from the middle, {} lines round", out, ring.len());
        }
    }
}
