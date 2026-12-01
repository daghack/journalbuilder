//! The glyph editor's middle: a toolbar, the canvas the glyph shown is
//! drawn on, large, to pick and drag its points and curves and add to it
//! with the pen tools, and the text preview. A port of the web editor's
//! glyph canvas and toolbar (`webapp/frontend/src/app/fonts/`): glyph
//! units, y down; the em square, a grid, the glyphset's guides, the
//! glyph's other variants and its reference picture show behind.

use std::rc::Rc;
use std::sync::Arc;

use gpui_kit::component::button::{Button, ButtonGroup, ButtonVariants};
use gpui_kit::component::checkbox::Checkbox;
use gpui_kit::component::input::{Input, Textarea};
use gpui_kit::component::{h_flex, v_flex, ActiveTheme, Disableable, Selectable, Sizable};
use gpui_kit::prelude::*;
use gpui_kit::*;
use image::RgbaImage;

use crate::app::Editor;
use crate::glyph_edit::{self as edit, PointRef, SegmentRef};
use crate::glyph_file::{self as file, Aff, Reference};
use crate::glyph_path::{self as gp, pt, GlyphPath, Pt, Segment};
use crate::glyphs::{GlyphDrag, GlyphTool, Handle};
use crate::select::Keys;

/// How near, in screen pixels, a press must be to a point or curve to take
/// it.
const HIT_PX: f64 = 8.0;
/// The grid points snap to, in glyph units.
const SNAP: f64 = 0.05;
/// How far the turning handle sits beyond its box, in screen pixels.
const TURN_PX: f64 = 26.0;
/// A point's marker's radius, in screen pixels.
const R: f32 = 4.0;
/// The most pixels along a placed reference picture's longer side.
const MAX_PICTURE_SIDE: f64 = 2048.0;

const INK: u32 = 0x2b1d12;
const PICKED: u32 = 0x9b2318;
const LINKED: u32 = 0x2a5d8a;
const PICTURE: u32 = 0x8a5a2a;

fn color(hex: u32, alpha: f32) -> Hsla {
    let mut c: Hsla = rgb(hex).into();
    c.a = alpha;
    c
}

/// What the pointer did over the canvas, where (logical pixels from its
/// top left).
#[derive(Clone, Copy, Debug)]
pub enum GlyphPointer {
    Down { at: [f32; 2], keys: Keys, clicks: usize, middle: bool },
    Move { at: [f32; 2], keys: Keys },
    Up { at: [f32; 2], keys: Keys },
}

/// The parent or reference tool's box, where it's placed: its corners
/// (top left, top right, bottom right, bottom left), its middle, the
/// middle of its top, the turning handle, and the map that placed it.
#[derive(Clone, Copy, Debug)]
pub struct Gizmo {
    pub corners: [Pt; 4],
    pub centre: Pt,
    pub top_mid: Pt,
    pub turn: Pt,
    pub m: Aff,
}

/// `path` as one gpui path through `at`: round ends and corners, or
/// dashed (`[on, off]` pixels) with flat ends. None if it has no segments.
pub fn stroke_path(path: &[gp::Stroke], at: &impl Fn(Pt) -> Point<Pixels>, width: f32, dash: Option<[f32; 2]>) -> Option<Path> {
    let cap = if dash.is_some() { LineCap::Butt } else { LineCap::Round };
    let join = if dash.is_some() { LineJoin::Miter } else { LineJoin::Round };
    let mut builder = PathBuilder::stroke(px(width)).with_style(PathStyle::Stroke(StrokeOptions { line_width: width, line_cap: cap, line_join: join, miter_limit: 4.0 }));
    if let Some([on, off]) = dash {
        builder = builder.dash_array(&[px(on), px(off)]);
    }
    let mut any = false;
    for stroke in path {
        if stroke.segments.is_empty() {
            continue;
        }
        builder.move_to(at(stroke.start));
        for s in &stroke.segments {
            match *s {
                Segment::L { to } => builder.line_to(at(to)),
                Segment::Q { c, to } => builder.curve_to(at(to), at(c)),
                Segment::C { c1, c2, to } => builder.cubic_bezier_to(at(to), at(c1), at(c2)),
            }
        }
        if stroke.closed {
            builder.close();
        }
        any = true;
    }
    if !any {
        return None;
    }
    builder.build().ok()
}

/// A line from `a` to `b`, `width` pixels wide, dashed or not.
fn line_path(a: Point<Pixels>, b: Point<Pixels>, width: f32, dash: Option<[f32; 2]>) -> Option<Path> {
    let mut builder = PathBuilder::stroke(px(width));
    if let Some([on, off]) = dash {
        builder = builder.dash_array(&[px(on), px(off)]);
    }
    builder.move_to(a);
    builder.line_to(b);
    builder.build().ok()
}

/// A closed polygon through `points`, outlined (`width` pixels) or
/// filled.
fn polygon_path(points: &[Point<Pixels>], width: Option<f32>, dash: Option<[f32; 2]>) -> Option<Path> {
    let mut builder = match width {
        Some(w) => PathBuilder::stroke(px(w)),
        None => PathBuilder::fill(),
    };
    if let Some([on, off]) = dash {
        builder = builder.dash_array(&[px(on), px(off)]);
    }
    builder.move_to(*points.first()?);
    for p in &points[1..] {
        builder.line_to(*p);
    }
    builder.close();
    builder.build().ok()
}

/// The square or circle of `radius` pixels about `c`.
fn marker(c: Point<Pixels>, radius: f32, round: bool, inside: Hsla, border: Hsla, border_width: f32) -> PaintQuad {
    let r = px(radius);
    let bounds = Bounds { origin: point(c.x - r, c.y - r), size: size(r * 2.0, r * 2.0) };
    quad(bounds, if round { Corners::all(r) } else { Corners::default() }, inside, Edges::all(px(border_width)), border, BorderStyle::default())
}

/// A corner drag of the box `frame` (corners top left, top right, bottom
/// right, bottom left) to `p`: scaled from the opposite corner (its centre
/// with `from_centre`), uniformly, or each way as far as the pointer is.
fn corner_gesture(frame: &[Pt; 4], i: usize, p: Pt, uniform: bool, from_centre: bool) -> Option<Aff> {
    let (tl, tr, bl) = (frame[0], frame[1], frame[3]);
    // The box's frame: the unit square to the glyph.
    let f: Aff = [tr.x - tl.x, tr.y - tl.y, bl.x - tl.x, bl.y - tl.y, tl.x, tl.y];
    let back = file::inverse(&f);
    let unit = [pt(0.0, 0.0), pt(1.0, 0.0), pt(1.0, 1.0), pt(0.0, 1.0)];
    let own = unit[i];
    let anchor = if from_centre { pt(0.5, 0.5) } else { unit[(i + 2) % 4] };
    let glyph_anchor = file::apply(&f, anchor);
    let Some(back) = back.filter(|_| !uniform) else {
        // As far along the diagonal as the pointer is.
        let d = pt(frame[i].x - glyph_anchor.x, frame[i].y - glyph_anchor.y);
        let length2 = d.x * d.x + d.y * d.y;
        if length2 < 1e-12 {
            return None;
        }
        let k = ((p.x - glyph_anchor.x) * d.x + (p.y - glyph_anchor.y) * d.y) / length2;
        return (k.abs() >= 1e-3).then(|| file::about(&file::scale(k, k), glyph_anchor.x, glyph_anchor.y));
    };
    let q = file::apply(&back, p);
    let kx = if own.x != anchor.x { (q.x - anchor.x) / (own.x - anchor.x) } else { 1.0 };
    let ky = if own.y != anchor.y { (q.y - anchor.y) / (own.y - anchor.y) } else { 1.0 };
    if kx.abs() < 1e-3 || ky.abs() < 1e-3 {
        return None;
    }
    Some(file::chain(&[back, file::about(&file::scale(kx, ky), anchor.x, anchor.y), f]))
}

/// `picture` placed: fitted in -1..1 (`file::reference_box`), then put
/// through `m`, its alpha times `opacity`. The image (BGRA, as gpui takes
/// it) of the box it covers, and that box in glyph units, `[x, y, width,
/// height]`.
pub fn warp_reference(picture: &RgbaImage, m: &Aff, opacity: f64) -> Option<(RgbaImage, [f64; 4])> {
    let (w, h) = (picture.width() as f64, picture.height() as f64);
    if w < 1.0 || h < 1.0 {
        return None;
    }
    let [bx, by, bw, bh] = file::reference_box(w, h);
    // A pixel of the picture to the glyph.
    let to_glyph = file::chain(&[file::scale(bw / w, bh / h), file::translate(bx, by), *m]);
    let back = file::inverse(&to_glyph)?;
    let corners = [pt(0.0, 0.0), pt(w, 0.0), pt(w, h), pt(0.0, h)].map(|c| file::apply(&to_glyph, c));
    let (x0, y0) = corners.iter().fold((f64::INFINITY, f64::INFINITY), |(x, y), c| (x.min(c.x), y.min(c.y)));
    let (x1, y1) = corners.iter().fold((f64::NEG_INFINITY, f64::NEG_INFINITY), |(x, y), c| (x.max(c.x), y.max(c.y)));
    // As many pixels per glyph unit as the picture has, as placed.
    let det = (to_glyph[0] * to_glyph[3] - to_glyph[1] * to_glyph[2]).abs();
    let mut per_unit = 1.0 / det.sqrt().max(1e-9);
    let longest = (x1 - x0).max(y1 - y0) * per_unit;
    if longest > MAX_PICTURE_SIDE {
        per_unit *= MAX_PICTURE_SIDE / longest;
    }
    let (ow, oh) = (((x1 - x0) * per_unit).ceil().max(1.0) as u32, ((y1 - y0) * per_unit).ceil().max(1.0) as u32);
    let source = picture.as_raw();
    let (iw, ih) = (picture.width() as i64, picture.height() as i64);
    let texel = |x: i64, y: i64| -> [f32; 4] {
        let i = ((y.clamp(0, ih - 1) * iw + x.clamp(0, iw - 1)) * 4) as usize;
        let a = source[i + 3] as f32 / 255.0;
        [source[i] as f32 * a, source[i + 1] as f32 * a, source[i + 2] as f32 * a, a]
    };
    let opacity = opacity.clamp(0.0, 1.0) as f32;
    let mut out = RgbaImage::new(ow, oh);
    for (j, row) in out.chunks_exact_mut(ow as usize * 4).enumerate() {
        for (i, pixel) in row.chunks_exact_mut(4).enumerate() {
            let g = pt(x0 + (i as f64 + 0.5) / per_unit, y0 + (j as f64 + 0.5) / per_unit);
            let q = file::apply(&back, g);
            if q.x < 0.0 || q.y < 0.0 || q.x >= w || q.y >= h {
                continue;
            }
            // Bilinear, premultiplied, between the pixel centres round it.
            let (sx, sy) = (q.x - 0.5, q.y - 0.5);
            let (fx, fy) = (sx.floor(), sy.floor());
            let (tx, ty) = ((sx - fx) as f32, (sy - fy) as f32);
            let (xi, yi) = (fx as i64, fy as i64);
            let (a, b, c, d) = (texel(xi, yi), texel(xi + 1, yi), texel(xi, yi + 1), texel(xi + 1, yi + 1));
            let mut v = [0.0f32; 4];
            for k in 0..4 {
                let top = a[k] + (b[k] - a[k]) * tx;
                let bottom = c[k] + (d[k] - c[k]) * tx;
                v[k] = top + (bottom - top) * ty;
            }
            if v[3] <= 0.0 {
                continue;
            }
            // BGRA, not premultiplied.
            pixel[0] = (v[2] / v[3]).round().clamp(0.0, 255.0) as u8;
            pixel[1] = (v[1] / v[3]).round().clamp(0.0, 255.0) as u8;
            pixel[2] = (v[0] / v[3]).round().clamp(0.0, 255.0) as u8;
            pixel[3] = (v[3] * opacity * 255.0).round().clamp(0.0, 255.0) as u8;
        }
    }
    Some((out, [x0, y0, ow as f64 / per_unit, oh as f64 / per_unit]))
}

/// Everything the canvas draws, in glyph units, as it was when it was
/// laid out.
struct GlyphScene {
    centre: Pt,
    scale: f64,
    guides: Vec<f64>,
    reference: Option<(Arc<RenderImage>, [f64; 4])>,
    siblings: Vec<GlyphPath>,
    inherited: Option<GlyphPath>,
    shown: Option<GlyphPath>,
    picked_segment: Option<(Pt, Segment)>,
    handles: Vec<(Pt, Pt)>,
    /// Each point: where, whether it's an anchor, a stroke's start, picked.
    points: Vec<(Pt, bool, bool, bool)>,
    pending: Option<Pt>,
    marquee: Option<[f64; 4]>,
    /// The parent or reference tool's box, and whether it's the
    /// reference's.
    gizmo: Option<(Gizmo, bool)>,
}

impl GlyphScene {
    fn paint(&self, bounds: Bounds<Pixels>, window: &mut Window) {
        let (w, h) = (f32::from(bounds.size.width) as f64, f32::from(bounds.size.height) as f64);
        let (ox, oy) = (f32::from(bounds.origin.x) as f64, f32::from(bounds.origin.y) as f64);
        let (s, c) = (self.scale, self.centre);
        let at = move |p: Pt| point(px((ox + (p.x - c.x) * s + w / 2.0) as f32), px((oy + (p.y - c.y) * s + h / 2.0) as f32));
        let frame = [c.x - w / 2.0 / s, c.y - h / 2.0 / s, w / s, h / s];
        let rect = |a: Pt, b: Pt| {
            let (a, b) = (at(a), at(b));
            Bounds { origin: point(a.x.min(b.x), a.y.min(b.y)), size: size((b.x - a.x).abs(), (b.y - a.y).abs()) }
        };
        window.paint_quad(fill(bounds, color(0xffffff, 1.0)));
        let em = rect(pt(-1.0, -1.0), pt(1.0, 1.0));
        window.paint_quad(fill(em, color(0xfffdf8, 1.0)));
        // The grid: tenths, or halves zoomed out; halves stronger, the axes
        // strongest.
        let step = if s > 150.0 { 0.1 } else { 0.5 };
        let kind = |v: f64| {
            if v.abs() < 1e-9 {
                color(0xb9b0a2, 1.0)
            } else if (v / 0.5 - (v / 0.5).round()).abs() < 1e-6 {
                color(0xd6cfc2, 1.0)
            } else {
                color(0xe9e4da, 1.0)
            }
        };
        for i in (frame[0] / step).ceil() as i64..=((frame[0] + frame[2]) / step).floor() as i64 {
            let x = i as f64 * step;
            let q = at(pt(x, 0.0));
            window.paint_quad(fill(Bounds { origin: point(q.x - px(0.5), bounds.origin.y), size: size(px(1.0), bounds.size.height) }, kind(x)));
        }
        for i in (frame[1] / step).ceil() as i64..=((frame[1] + frame[3]) / step).floor() as i64 {
            let y = i as f64 * step;
            let q = at(pt(0.0, y));
            window.paint_quad(fill(Bounds { origin: point(bounds.origin.x, q.y - px(0.5)), size: size(bounds.size.width, px(1.0)) }, kind(y)));
        }
        window.paint_quad(quad(em, Corners::default(), transparent_black(), Edges::all(px(1.25)), color(0xb39a6e, 1.0), BorderStyle::default()));
        if let Some((image, [x, y, rw, rh])) = &self.reference {
            let _ = window.paint_image(bounds, rect(pt(*x, *y), pt(x + rw, y + rh)), Corners::default(), image.clone(), 0, false);
        }
        for y in &self.guides {
            let q = at(pt(0.0, *y));
            if let Some(line) = line_path(point(bounds.origin.x, q.y), point(bounds.origin.x + bounds.size.width, q.y), 1.0, Some([6.0, 4.0])) {
                window.paint_path(line, color(0xc9a227, 1.0));
            }
        }
        for path in &self.siblings {
            if let Some(built) = stroke_path(path, &at, 2.0, None) {
                window.paint_path(built, color(0xd7cfc3, 1.0));
            }
        }
        let ink_width = (0.09 * s) as f32;
        if let Some(path) = &self.inherited {
            if let Some(built) = stroke_path(path, &at, ink_width, None) {
                window.paint_path(built, color(LINKED, 0.16));
            }
            if let Some(built) = stroke_path(path, &at, 1.5, Some([5.0, 3.0])) {
                window.paint_path(built, color(LINKED, 1.0));
            }
        }
        if let Some(path) = &self.shown {
            if let Some(built) = stroke_path(path, &at, ink_width, None) {
                window.paint_path(built, color(INK, 0.18));
            }
            if let Some(built) = stroke_path(path, &at, 1.5, None) {
                window.paint_path(built, color(INK, 1.0));
            }
        }
        if let Some((from, segment)) = &self.picked_segment {
            let one = [gp::Stroke { start: *from, segments: vec![*segment], closed: false }];
            if let Some(built) = stroke_path(&one, &at, 3.0, None) {
                window.paint_path(built, color(PICKED, 1.0));
            }
        }
        for (a, b) in &self.handles {
            if let Some(line) = line_path(at(*a), at(*b), 1.0, None) {
                window.paint_path(line, color(0x8a8378, 1.0));
            }
        }
        for (p, anchor, start, picked) in &self.points {
            let q = at(*p);
            let (inside, border) = match (*picked, *anchor, *start) {
                (true, ..) => (color(PICKED, 1.0), color(PICKED, 1.0)),
                (false, true, true) => (color(INK, 1.0), color(INK, 1.0)),
                (false, true, false) => (white(), color(INK, 1.0)),
                (false, false, _) => (white(), color(0x5a3d8a, 1.0)),
            };
            window.paint_quad(if *anchor { marker(q, R, false, inside, border, 1.5) } else { marker(q, R * 0.9, true, inside, border, 1.5) });
        }
        if let Some(p) = self.pending {
            window.paint_quad(marker(at(p), R * 1.4, true, color(PICKED, 1.0), transparent_black(), 0.0));
        }
        if let Some([x, y, mw, mh]) = self.marquee {
            let corners = [at(pt(x, y)), at(pt(x + mw, y)), at(pt(x + mw, y + mh)), at(pt(x, y + mh))];
            window.paint_quad(fill(rect(pt(x, y), pt(x + mw, y + mh)), color(PICKED, 0.08)));
            if let Some(outline) = polygon_path(&corners, Some(1.0), Some([4.0, 3.0])) {
                window.paint_path(outline, color(PICKED, 1.0));
            }
        }
        if let Some((g, reference)) = &self.gizmo {
            let hue = if *reference { PICTURE } else { LINKED };
            let corners = g.corners.map(at);
            if let Some(inside) = polygon_path(&corners, None, None) {
                window.paint_path(inside, color(hue, 0.04));
            }
            if let Some(outline) = polygon_path(&corners, Some(1.0), None) {
                window.paint_path(outline, color(hue, 1.0));
            }
            if let Some(stem) = line_path(at(g.top_mid), at(g.turn), 1.0, None) {
                window.paint_path(stem, color(hue, 1.0));
            }
            window.paint_quad(marker(at(g.turn), R * 1.3, true, white(), color(hue, 1.0), 1.25));
            for corner in corners {
                window.paint_quad(marker(corner, R * 1.1, false, white(), color(hue, 1.0), 1.25));
            }
        }
    }
}

impl Editor {
    // ---- the view ----

    /// Show the glyph, its other variants and the guides, whole.
    fn fit_glyph(&mut self) -> bool {
        let size = self.glyphs.canvas.bounds.get().size;
        let (w, h) = (f32::from(size.width) as f64, f32::from(size.height) as f64);
        if w <= 0.0 || h <= 0.0 {
            return false;
        }
        let mut b = [-1.0f64, -1.0, 1.0, 1.0];
        if let Some(glyph) = self.glyphs.glyph() {
            for path in self.glyphs.drawn_variants(&glyph.key) {
                if let Some(g) = gp::bounds(&path) {
                    b = [b[0].min(g[0]), b[1].min(g[1]), b[2].max(g[2]), b[3].max(g[3])];
                }
            }
        }
        let (bw, bh) = (b[2] - b[0], b[3] - b[1]);
        self.glyphs.canvas.scale = ((w - 40.0) / (bw * 1.15)).min((h - 40.0) / (bh * 1.15)).max(20.0);
        self.glyphs.canvas.centre = pt((b[0] + b[2]) / 2.0, (b[1] + b[3]) / 2.0);
        true
    }

    pub(crate) fn glyph_tool(&mut self, tool: GlyphTool, cx: &mut Context<Editor>) {
        if tool == GlyphTool::Parent && self.glyphs.link().is_none() {
            return;
        }
        if tool == GlyphTool::Reference && self.glyphs.glyph().is_none_or(|g| g.reference.is_none()) {
            return;
        }
        self.glyphs.tool = tool;
        cx.notify();
    }

    /// Picture `name`, read (once).
    fn glyph_picture(&mut self, name: &str) -> Option<Arc<RgbaImage>> {
        if let Some(known) = self.glyphs.pictures.get(name) {
            return known.clone();
        }
        let read = self.picture_path(name).and_then(|path| image::open(&path).ok()).map(|image| Arc::new(image.to_rgba8()));
        self.glyphs.pictures.insert(name.to_string(), read.clone());
        read
    }

    /// The reference picture's size, in pixels, if the glyph shown has one
    /// that reads.
    fn reference_size(&mut self) -> Option<(f64, f64)> {
        let name = self.glyphs.glyph()?.reference.as_ref()?.image.clone();
        self.glyph_picture(&name).map(|p| (p.width() as f64, p.height() as f64))
    }

    /// The reference picture as placed, behind the glyph: made again when
    /// it's moved, or its picture or opacity change.
    fn reference_shown(&mut self) -> Option<(Arc<RenderImage>, [f64; 4])> {
        if !self.glyphs.show_reference {
            return None;
        }
        let reference: Reference = self.glyphs.glyph()?.reference.clone()?;
        let picture = self.glyph_picture(&reference.image)?;
        let m = file::placement_affine(&reference.place);
        let opacity = reference.opacity.unwrap_or(1.0);
        let key = format!("{}|{:?}|{}", reference.image, m, opacity);
        if let Some((made_for, image, rect)) = &self.glyphs.warped
            && *made_for == key {
            return Some((image.clone(), *rect));
        }
        let (pixels, rect) = warp_reference(&picture, &m, opacity)?;
        let image = crate::page_view::render_image(pixels);
        if let Some((_, old, _)) = self.glyphs.warped.replace((key, image.clone(), rect)) {
            self.glyphs.retired.push(old);
        }
        Some((image, rect))
    }

    /// The parent or reference tool's box, where it's placed.
    fn glyph_gizmo(&self, picture: Option<(f64, f64)>) -> Option<Gizmo> {
        let (b, m) = match self.glyphs.tool {
            GlyphTool::Parent => {
                let link = self.glyphs.link()?;
                // A flat or empty parent gets a box with room to grab.
                let pad = |lo: f64, hi: f64| if hi - lo < 0.1 { ((lo + hi) / 2.0 - 0.05, (lo + hi) / 2.0 + 0.05) } else { (lo, hi) };
                let ((x0, x1), (y0, y1)) = match self.glyphs.parent_path().and_then(|p| gp::bounds(&p)) {
                    Some(b) => (pad(b[0], b[2]), pad(b[1], b[3])),
                    None => ((-1.0, 1.0), (-1.0, 1.0)),
                };
                ([x0, y0, x1 - x0, y1 - y0], file::placement_affine(&link.place))
            }
            GlyphTool::Reference => {
                let reference = self.glyphs.glyph()?.reference.as_ref()?;
                let (w, h) = picture?;
                (file::reference_box(w, h), file::placement_affine(&reference.place))
            }
            _ => return None,
        };
        let corners = [pt(b[0], b[1]), pt(b[0] + b[2], b[1]), pt(b[0] + b[2], b[1] + b[3]), pt(b[0], b[1] + b[3])].map(|c| file::apply(&m, c));
        let mid = |a: Pt, b: Pt| pt((a.x + b.x) / 2.0, (a.y + b.y) / 2.0);
        let top_mid = mid(corners[0], corners[1]);
        let centre = mid(corners[0], corners[2]);
        let out = pt(top_mid.x - centre.x, top_mid.y - centre.y);
        let length = out.x.hypot(out.y);
        let unit = if length > 1e-9 { pt(out.x / length, out.y / length) } else { pt(0.0, -1.0) };
        let scale = self.glyphs.canvas.scale;
        let turn = pt(top_mid.x + unit.x * TURN_PX / scale, top_mid.y + unit.y * TURN_PX / scale);
        Some(Gizmo { corners, centre, top_mid, turn, m })
    }

    fn glyph_snapped(&self, p: Pt, keys: Keys) -> Pt {
        if !self.glyphs.snap || keys.alt {
            return p;
        }
        pt((p.x / SNAP).round() * SNAP, (p.y / SNAP).round() * SNAP)
    }

    /// The point nearest `p`, if one's near enough to take.
    fn glyph_point_at(&self, p: Pt) -> Option<PointRef> {
        let path = self.glyphs.shown()?;
        let scale = self.glyphs.canvas.scale;
        let mut best: Option<(PointRef, f64)> = None;
        for (r, q) in edit::all_points(&path) {
            // Anchors before controls on top of them.
            let d = gp::dist(q, p) * scale - if edit::is_anchor(&r) { 0.5 } else { 0.0 };
            if d <= HIT_PX && best.is_none_or(|(_, bd)| d < bd) {
                best = Some((r, d));
            }
        }
        best.map(|(r, _)| r)
    }

    /// The curve nearest `p`, and how far along it, if one's near enough.
    fn glyph_segment_at(&self, p: Pt) -> Option<(SegmentRef, f64)> {
        let path = self.glyphs.shown()?;
        let scale = self.glyphs.canvas.scale;
        let mut best: Option<(SegmentRef, f64, f64)> = None;
        for (r, from, segment) in edit::segments_of(&path) {
            let (t, distance) = gp::nearest_on_segment(from, &segment, p);
            let d = distance * scale;
            if d <= HIT_PX && best.is_none_or(|(_, _, bd)| d < bd) {
                best = Some((r, t, d));
            }
        }
        best.map(|(r, t, _)| (r, t))
    }

    fn next_drag_key(&mut self) -> String {
        self.glyphs.drags += 1;
        format!("drag:glyph-{}", self.glyphs.drags)
    }

    // ---- input ----

    pub(crate) fn on_glyph_pointer(&mut self, pointer: GlyphPointer, window: &mut Window, cx: &mut Context<Editor>) {
        match pointer {
            GlyphPointer::Down { at, keys, clicks, middle } => self.glyph_down(at, keys, clicks, middle, window, cx),
            GlyphPointer::Move { at, keys } => self.glyph_move(at, keys, false, cx),
            GlyphPointer::Up { at, keys } => self.glyph_up(at, keys, cx),
        }
    }

    pub(crate) fn glyph_down(&mut self, at: [f32; 2], keys: Keys, clicks: usize, middle: bool, window: &mut Window, cx: &mut Context<Editor>) {
        window.focus(&self.glyphs.focus, cx);
        let p = self.glyphs.canvas.to_glyph(at);
        if middle || (keys.shift && keys.alt) {
            self.glyphs.drag = Some(GlyphDrag::Pan { at, centre: self.glyphs.canvas.centre });
            cx.notify();
            return;
        }
        let tool = self.glyphs.tool;
        if matches!(tool, GlyphTool::Parent | GlyphTool::Reference) {
            let picture = self.reference_size();
            let Some(g) = self.glyph_gizmo(picture) else { return };
            let scale = self.glyphs.canvas.scale;
            let near = |q: Pt| gp::dist(q, p) * scale <= HIT_PX;
            let how = match g.corners.iter().position(|c| near(*c)) {
                Some(i) => Handle::Corner(i),
                None if near(g.turn) => Handle::Turn,
                None => Handle::Move,
            };
            let key = self.next_drag_key();
            self.glyphs.live = true;
            self.glyphs.drag = Some(GlyphDrag::Place { how, from: p, start: g.m, frame: g.corners, centre: g.centre, key });
            cx.notify();
            return;
        }
        let Some(Ok(path)) = self.glyphs.current() else { return };
        match tool {
            GlyphTool::Select => {
                let hit = self.glyph_point_at(p);
                // Double-click a curve to add a point there.
                if clicks >= 2 && hit.is_none()
                    && let Some((segment, t)) = self.glyph_segment_at(p) {
                    let (split, anchor) = edit::split_at(&path, segment, t);
                    self.set_glyph_path(&split, "Add Point", None, cx);
                    self.glyphs.picked_segment = None;
                    self.glyphs.picked = vec![anchor];
                    cx.notify();
                    return;
                }
                if let Some(hit) = hit {
                    let mut picked = self.glyphs.picked.clone();
                    if keys.shift {
                        if picked.contains(&hit) {
                            picked.retain(|r| *r != hit);
                        } else {
                            picked.push(hit);
                        }
                    } else if !picked.contains(&hit) {
                        picked = vec![hit];
                    }
                    self.glyphs.picked = picked.clone();
                    self.glyphs.picked_segment = None;
                    let lead = edit::get_point(&path, &hit).unwrap_or(p);
                    self.glyphs.drag_step = "Move Points";
                    self.glyphs.drag_key = self.next_drag_key();
                    self.glyphs.drag = Some(GlyphDrag::Points { from: p, base: path, refs: picked, lead, moved: false });
                } else if let Some((segment, _)) = self.glyph_segment_at(p) {
                    self.glyphs.picked_segment = Some(segment);
                    self.glyphs.picked.clear();
                } else {
                    self.glyphs.drag = Some(GlyphDrag::Marquee { from: p, to: p, add: keys.shift });
                    if !keys.shift {
                        self.glyphs.picked.clear();
                        self.glyphs.picked_segment = None;
                    }
                }
            }
            GlyphTool::Dot => {
                let q = self.glyph_snapped(p, keys);
                let mut next = path.clone();
                next.push(gp::dot(q));
                self.set_glyph_path(&next, "Add Dot", None, cx);
            }
            GlyphTool::Ellipse => {
                let q = self.glyph_snapped(p, keys);
                self.glyphs.drag_key = self.next_drag_key();
                self.glyphs.live = true;
                self.glyphs.drag = Some(GlyphDrag::Ellipse { centre: q, base: path, to: q });
            }
            GlyphTool::Stroke => {
                // Where the next stroke begins; it's added with its first
                // segment.
                self.glyphs.pending_start = Some(self.glyph_snapped(p, keys));
                self.glyphs.picked.clear();
                self.glyphs.picked_segment = None;
                self.glyphs.tool = GlyphTool::Line;
            }
            GlyphTool::Line | GlyphTool::Quad | GlyphTool::Cubic => {
                // Carry a stroke on (or the one just begun); then drag the
                // new point into place.
                let Some(kind) = tool.kind() else { return };
                let q = self.glyph_snapped(p, keys);
                let (added, anchor) = match self.glyphs.pending_start.take() {
                    Some(start) => {
                        let (begun, _) = edit::begin_stroke(&path, start);
                        edit::extend(&begun, path.len(), kind, q)
                    }
                    None => edit::extend(&path, edit::stroke_to_extend(&path, &self.glyphs.picked), kind, q),
                };
                self.glyphs.draft = Some(added.clone());
                self.glyphs.picked = vec![anchor];
                self.glyphs.picked_segment = None;
                self.glyphs.drag_step = match kind {
                    gp::Kind::L => "Add Line",
                    gp::Kind::Q => "Add Quadratic",
                    gp::Kind::C => "Add Cubic",
                };
                self.glyphs.drag_key = self.next_drag_key();
                self.glyphs.live = true;
                self.glyphs.drag = Some(GlyphDrag::Points { from: p, base: added, refs: vec![anchor], lead: q, moved: true });
            }
            GlyphTool::Parent | GlyphTool::Reference => {}
        }
        cx.notify();
    }

    /// `pressed`: from a script, which drags without a button.
    pub(crate) fn glyph_move(&mut self, at: [f32; 2], keys: Keys, _pressed: bool, cx: &mut Context<Editor>) {
        let p = self.glyphs.canvas.to_glyph(at);
        self.glyphs.cursor = Some(p);
        let Some(drag) = self.glyphs.drag.clone() else {
            cx.notify();
            return;
        };
        let scale = self.glyphs.canvas.scale;
        match drag {
            GlyphDrag::Pan { at: from, centre } => {
                self.glyphs.canvas.centre = pt(centre.x - (at[0] - from[0]) as f64 / scale, centre.y - (at[1] - from[1]) as f64 / scale);
            }
            GlyphDrag::Marquee { from, add, .. } => self.glyphs.drag = Some(GlyphDrag::Marquee { from, to: p, add }),
            GlyphDrag::Place { how, from, start, frame, centre, key } => {
                let t = match how {
                    Handle::Move => {
                        let mut by = [p.x - from.x, p.y - from.y];
                        if keys.shift {
                            by = if by[0].abs() >= by[1].abs() { [by[0], 0.0] } else { [0.0, by[1]] };
                        }
                        if self.glyphs.snap && !keys.alt {
                            // Where it's moved to on the grid, not by a step
                            // of it.
                            let to = [start[4] + by[0], start[5] + by[1]];
                            by = [(to[0] / SNAP).round() * SNAP - start[4], (to[1] / SNAP).round() * SNAP - start[5]];
                        }
                        Some(file::translate(by[0], by[1]))
                    }
                    Handle::Turn => {
                        let mut degrees = ((p.y - centre.y).atan2(p.x - centre.x) - (from.y - centre.y).atan2(from.x - centre.x)).to_degrees();
                        if keys.shift {
                            degrees = (degrees / 15.0).round() * 15.0;
                        }
                        Some(file::about(&file::rotate(degrees), centre.x, centre.y))
                    }
                    Handle::Corner(i) => corner_gesture(&frame, i, p, !keys.shift, keys.alt),
                };
                if let Some(t) = t {
                    let m = file::chain(&[start, t]);
                    if self.glyphs.tool == GlyphTool::Parent {
                        self.set_link_placement("Place Parent", Some(&key), |place| file::with_placement(place, &m), cx);
                    } else {
                        self.update_reference("Place Picture", Some(&key), |r| Reference { place: file::with_placement(&r.place, &m), ..r.clone() }, cx);
                    }
                }
            }
            GlyphDrag::Ellipse { centre, base, .. } => {
                let to = self.glyph_snapped(p, keys);
                self.glyphs.drag = Some(GlyphDrag::Ellipse { centre, base: base.clone(), to });
                let mut next = base;
                next.push(ellipse_for(centre, to, keys.shift));
                self.glyphs.draft = Some(next.clone());
                let key = self.glyphs.drag_key.clone();
                self.set_glyph_path(&next, "Add Ellipse", Some(&key), cx);
            }
            GlyphDrag::Points { from, base, refs, lead, moved } => {
                if !moved && gp::dist(p, from) * scale < 3.0 {
                    return;
                }
                // Snap the point grabbed; the others keep their places
                // relative to it.
                let target = self.glyph_snapped(pt(lead.x + p.x - from.x, lead.y + p.y - from.y), keys);
                let next = edit::move_points(&base, &refs, pt(target.x - lead.x, target.y - lead.y));
                self.glyphs.drag = Some(GlyphDrag::Points { from, base, refs, lead, moved: true });
                self.glyphs.draft = Some(next.clone());
                self.glyphs.live = true;
                let (step, key) = (self.glyphs.drag_step, self.glyphs.drag_key.clone());
                self.set_glyph_path(&next, step, Some(&key), cx);
            }
        }
        cx.notify();
    }

    pub(crate) fn glyph_up(&mut self, at: [f32; 2], keys: Keys, cx: &mut Context<Editor>) {
        let p = self.glyphs.canvas.to_glyph(at);
        let drag = self.glyphs.drag.take();
        let draft = self.glyphs.draft.take();
        // What's let go of is written now.
        self.glyphs.live = false;
        let key = self.glyphs.drag_key.clone();
        match drag {
            Some(GlyphDrag::Marquee { from, add, .. }) => {
                let (x0, x1, y0, y1) = (from.x.min(p.x), from.x.max(p.x), from.y.min(p.y), from.y.max(p.y));
                if let Some(path) = self.glyphs.shown() {
                    let inside: Vec<PointRef> = edit::all_points(&path).into_iter().filter(|(_, q)| q.x >= x0 && q.x <= x1 && q.y >= y0 && q.y <= y1).map(|(r, _)| r).collect();
                    if add {
                        for r in inside {
                            if !self.glyphs.picked.contains(&r) {
                                self.glyphs.picked.push(r);
                            }
                        }
                    } else {
                        self.glyphs.picked = inside;
                    }
                }
            }
            Some(GlyphDrag::Ellipse { centre, base, to }) => {
                let small = gp::dist(centre, to) * self.glyphs.canvas.scale < 4.0;
                let shape = if small { gp::ellipse(centre.x, centre.y, 0.2, 0.2, -90.0) } else { ellipse_for(centre, to, keys.shift) };
                let mut next = base;
                next.push(shape);
                self.set_glyph_path(&next, "Add Ellipse", Some(&key), cx);
            }
            Some(GlyphDrag::Points { moved: true, .. }) => {
                if let Some(draft) = draft {
                    let step = self.glyphs.drag_step;
                    self.set_glyph_path(&draft, step, Some(&key), cx);
                }
            }
            _ => {}
        }
        self.finish_live(cx);
        cx.notify();
    }

    /// A key pressed over the canvas: whether it did something.
    pub(crate) fn glyph_key(&mut self, key: &str, keys: Keys, cx: &mut Context<Editor>) -> bool {
        let step = if keys.shift { 0.1 } else { 0.01 };
        let key = key.to_ascii_lowercase();
        match key.as_str() {
            "left" => self.nudge_picked(-step, 0.0, cx),
            "right" => self.nudge_picked(step, 0.0, cx),
            "up" => self.nudge_picked(0.0, -step, cx),
            "down" => self.nudge_picked(0.0, step, cx),
            "delete" | "backspace" => self.delete_picked(cx),
            "escape" => {
                self.glyphs.pending_start = None;
                self.glyphs.picked.clear();
                self.glyphs.picked_segment = None;
                self.glyphs.tool = GlyphTool::Select;
            }
            "f" => self.glyphs.canvas.fit_wanted = true,
            "p" if self.glyphs.link().is_some() => self.glyphs.tool = GlyphTool::Parent,
            "r" if self.glyphs.glyph().is_some_and(|g| g.reference.is_some()) => self.glyphs.tool = GlyphTool::Reference,
            _ => match GlyphTool::ALL.iter().find(|(_, _, k, _)| *k == key) {
                Some((tool, ..)) => self.glyphs.tool = *tool,
                None => return false,
            },
        }
        cx.notify();
        true
    }

    fn on_glyph_key_down(&mut self, event: &KeyDownEvent, _: &mut Window, cx: &mut Context<Editor>) {
        let m = &event.keystroke.modifiers;
        if m.control || m.platform || m.alt {
            return;
        }
        if self.glyph_key(&event.keystroke.key, Keys { shift: m.shift, alt: false, cmd: false }, cx) {
            cx.stop_propagation();
        }
    }

    fn glyph_in_view(&self, position: Point<Pixels>) -> [f32; 2] {
        let origin = self.glyphs.canvas.bounds.get().origin;
        [f32::from(position.x - origin.x), f32::from(position.y - origin.y)]
    }

    fn on_glyph_scroll(&mut self, event: &ScrollEvent, window: &mut Window, cx: &mut Context<Editor>) {
        let delta = event.delta.pixel_delta(window.line_height());
        let (dx, dy) = (f32::from(delta.x) as f64, f32::from(delta.y) as f64);
        let canvas = &mut self.glyphs.canvas;
        if event.modifiers.platform || event.modifiers.control {
            // Zoom about the pointer.
            let at = {
                let origin = canvas.bounds.get().origin;
                [f32::from(event.position.x - origin.x), f32::from(event.position.y - origin.y)]
            };
            let before = canvas.to_glyph(at);
            canvas.zoom((dy / 300.0).exp());
            let after = canvas.to_glyph(at);
            canvas.centre = pt(canvas.centre.x + before.x - after.x, canvas.centre.y + before.y - after.y);
        } else {
            canvas.centre = pt(canvas.centre.x - dx / canvas.scale, canvas.centre.y - dy / canvas.scale);
        }
        cx.notify();
    }

    fn on_glyph_pinch(&mut self, event: &PinchEvent, cx: &mut Context<Editor>) {
        let at = self.glyph_in_view(event.position);
        let canvas = &mut self.glyphs.canvas;
        let before = canvas.to_glyph(at);
        canvas.zoom(1.0 + event.delta as f64);
        let after = canvas.to_glyph(at);
        canvas.centre = pt(canvas.centre.x + before.x - after.x, canvas.centre.y + before.y - after.y);
        cx.notify();
    }

    // ---- what's drawn ----

    fn glyph_scene(&mut self) -> GlyphScene {
        let reference = self.reference_shown();
        let picture = self.reference_size();
        let gizmo = self.glyph_gizmo(picture).map(|g| (g, self.glyphs.tool == GlyphTool::Reference));
        let g = &self.glyphs;
        let shown = g.shown();
        let selection = g.selection;
        let siblings = match (g.onion, g.glyph(), selection) {
            (true, Some(glyph), Some((_, variant))) => g.drawn_variants(&glyph.key).into_iter().enumerate().filter(|(i, _)| *i != variant).map(|(_, p)| p).collect(),
            _ => Vec::new(),
        };
        let (mut points, mut handles, mut picked_segment) = (Vec::new(), Vec::new(), None);
        if let Some(path) = &shown {
            for (r, q) in edit::all_points(path) {
                points.push((q, edit::is_anchor(&r), r.i < 0, g.picked.contains(&r)));
            }
            for (r, from, segment) in edit::segments_of(path) {
                match segment {
                    Segment::L { .. } => {}
                    Segment::Q { c, to } => handles.extend([(from, c), (c, to)]),
                    Segment::C { c1, c2, to } => handles.extend([(from, c1), (c2, to)]),
                }
                if g.picked_segment == Some(r) {
                    picked_segment = Some((from, segment));
                }
            }
        }
        let marquee = match &g.drag {
            Some(GlyphDrag::Marquee { from, to, .. }) => Some([from.x.min(to.x), from.y.min(to.y), (to.x - from.x).abs(), (to.y - from.y).abs()]),
            _ => None,
        };
        GlyphScene {
            centre: g.canvas.centre,
            scale: g.canvas.scale,
            guides: g.guides().into_iter().map(|(_, y)| y).collect(),
            reference,
            siblings,
            inherited: g.inherited().filter(|p| !p.is_empty()),
            shown,
            picked_segment,
            handles,
            points,
            pending: g.pending_start,
            marquee,
            gizmo,
        }
    }

    /// The glyph editor: its toolbar, canvas and text preview.
    pub(crate) fn glyph_editor_view(&mut self, window: &mut Window, cx: &mut Context<Editor>) -> AnyElement {
        if self.glyphs.focus_wanted {
            self.glyphs.focus_wanted = false;
            window.focus(&self.glyphs.focus, cx);
        }
        if self.glyphs.canvas.fit_wanted && self.fit_glyph() {
            self.glyphs.canvas.fit_wanted = false;
        }
        let scene = self.glyph_scene();
        let cell = self.glyphs.canvas.bounds.clone();
        let this = cx.entity().downgrade();
        let input: Rc<dyn Fn(GlyphPointer, &mut Window, &mut App)> = Rc::new(move |pointer, window, cx| {
            let _ = this.update(cx, |editor, cx| editor.on_glyph_pointer(pointer, window, cx));
        });
        let cursor = match (&self.glyphs.drag, self.glyphs.tool) {
            (Some(GlyphDrag::Pan { .. }), _) => CursorStyle::ClosedHand,
            (Some(GlyphDrag::Place { .. }), _) => CursorStyle::ClosedHand,
            (_, GlyphTool::Select) => CursorStyle::Arrow,
            (_, GlyphTool::Parent | GlyphTool::Reference) => CursorStyle::OpenHand,
            _ => CursorStyle::Crosshair,
        };
        let element = canvas(
            move |bounds, window, _| {
                if cell.get() != bounds {
                    cell.set(bounds);
                    window.refresh();
                }
                window.insert_hitbox(bounds, HitboxBehavior::Normal)
            },
            move |bounds, hitbox, window, _| {
                let origin = bounds.origin;
                let in_view = move |position: Point<Pixels>| [f32::from(position.x - origin.x), f32::from(position.y - origin.y)];
                let keys = |m: &Modifiers| Keys { shift: m.shift, alt: m.alt, cmd: m.platform };
                window.set_cursor_style(cursor, &hitbox);
                {
                    let (input, hitbox) = (input.clone(), hitbox.clone());
                    window.on_mouse_event(move |event: &MouseDownEvent, phase, window, cx| {
                        let middle = event.button == MouseButton::Middle;
                        if phase == DispatchPhase::Bubble && (event.button == MouseButton::Left || middle) && hitbox.is_hovered(window) {
                            input(GlyphPointer::Down { at: in_view(event.position), keys: keys(&event.modifiers), clicks: event.click_count, middle }, window, cx);
                        }
                    });
                }
                {
                    let input = input.clone();
                    window.on_mouse_event(move |event: &MouseMoveEvent, phase, window, cx| {
                        if phase == DispatchPhase::Bubble {
                            input(GlyphPointer::Move { at: in_view(event.position), keys: keys(&event.modifiers) }, window, cx);
                        }
                    });
                }
                {
                    let input = input.clone();
                    window.on_mouse_event(move |event: &MouseUpEvent, phase, window, cx| {
                        if phase == DispatchPhase::Bubble && matches!(event.button, MouseButton::Left | MouseButton::Middle) {
                            input(GlyphPointer::Up { at: in_view(event.position), keys: keys(&event.modifiers) }, window, cx);
                        }
                    });
                }
                window.with_content_mask(Some(ContentMask { bounds }), |window| scene.paint(bounds, window));
            },
        )
        .size_full();

        // Labels over the canvas: the em square's edges, the guides, what's
        // wrong, and where the pointer is.
        let canvas_state = &self.glyphs.canvas;
        let label = |text: String, x: f32, y: f32, align: i8, color_hex: u32, size_px: f32| {
            let width = 120.0;
            let left = match align {
                -1 => x - width,
                0 => x - width / 2.0,
                _ => x,
            };
            div()
                .absolute()
                .left(px(left))
                .top(px(y))
                .w(px(width))
                .text_size(px(size_px))
                .line_height(px(size_px + 2.0))
                .text_color(color(color_hex, 1.0))
                .when(align == -1, |d| d.text_right())
                .when(align == 0, |d| d.text_center())
                .child(text)
        };
        let mut labels: Vec<AnyElement> = Vec::new();
        for (text, x, y, dx, dy, align) in [("-1", -1.0, 0.0, -4.0f32, -6.0f32, -1i8), ("1", 1.0, 0.0, 4.0, -6.0, 1), ("-1", 0.0, -1.0, 0.0, -16.0, 0), ("1", 0.0, 1.0, 0.0, 4.0, 0)] {
            let [qx, qy] = canvas_state.to_view(pt(x, y));
            labels.push(label(text.to_string(), qx + dx, qy + dy, align, 0x9a8562, 10.0).into_any_element());
        }
        let left_edge = canvas_state.to_view(pt(canvas_state.frame()[0], 0.0))[0];
        for (name, y) in self.glyphs.guides() {
            let [_, qy] = canvas_state.to_view(pt(0.0, y));
            labels.push(label(name.to_string(), left_edge + 6.0, qy - 17.0, 1, 0x9a7c12, 11.0).into_any_element());
        }
        let theme = cx.theme();
        let problem = match self.glyphs.current() {
            Some(Err(err)) => Some(format!("This variant's path data doesn't read: {}. Delete the variant, or put its file right.", err)),
            _ => match self.glyphs.draw_error() {
                Some(err) => Some(format!("This glyph can't be drawn: {}. Link it to another glyph in the panel on the right.", err)),
                None if self.glyphs.selection.is_none() => Some("Pick a glyph on the left, or add one.".to_string()),
                None => None,
            },
        };
        let readout = {
            let one = match (&self.glyphs.picked[..], self.glyphs.shown()) {
                ([r], Some(path)) => edit::get_point(&path, r),
                _ => None,
            };
            one.map(|p| format!("picked {:.3}, {:.3}", p.x, p.y)).or_else(|| self.glyphs.cursor.map(|p| format!("{:.3}, {:.3}", p.x, p.y))).unwrap_or_default()
        };
        let canvas_area = div()
            .id("glyph-canvas")
            .relative()
            .flex_1()
            .min_h_0()
            .overflow_hidden()
            .track_focus(&self.glyphs.focus)
            .key_context("GlyphView")
            .on_key_down(cx.listener(Self::on_glyph_key_down))
            .on_scroll(cx.listener(Self::on_glyph_scroll))
            .on_pinch(cx.listener(|this, event: &PinchEvent, _, cx| this.on_glyph_pinch(event, cx)))
            .child(element)
            .children(labels)
            .children(problem.map(|text| div().absolute().left(px(12.)).right(px(12.)).top(px(12.)).px_2().py_1p5().rounded_md().text_xs().bg(theme.danger.opacity(0.12)).text_color(theme.danger).child(text)))
            .child(div().absolute().right(px(8.)).bottom(px(6.)).text_xs().text_color(color(0x6b645a, 1.0)).child(readout));
        v_flex().size_full().child(self.glyph_toolbar(cx)).child(canvas_area).child(self.glyph_preview_panel(cx)).into_any_element()
    }

    fn glyph_toolbar(&self, cx: &mut Context<Editor>) -> impl IntoElement {
        let theme = cx.theme();
        let (border, background, muted) = (theme.border, theme.background, theme.muted_foreground);
        let tool = self.glyphs.tool;
        let tools = ButtonGroup::new("glyph-tools")
            .small()
            .outline()
            .children(GlyphTool::ALL.iter().enumerate().map(|(i, (t, name, _, tip))| Button::new(("glyph-tool", i)).label(*name).selected(*t == tool).tooltip(*tip)))
            .on_click(cx.listener(|this, clicked: &Vec<usize>, _, cx| {
                if let Some((t, ..)) = clicked.first().and_then(|i| GlyphTool::ALL.get(*i)) {
                    this.glyph_tool(*t, cx);
                }
            }));
        let linked = self.glyphs.link().is_some();
        let has_reference = self.glyphs.glyph().is_some_and(|g| g.reference.is_some());
        let parent = Button::new("glyph-parent")
            .label("Parent")
            .small()
            .outline()
            .selected(tool == GlyphTool::Parent)
            .disabled(!linked)
            .tooltip(if linked {
                "Move, turn and scale the glyph this one is drawn from: drag it, its corners or the round handle; Shift for 15° turns or a free scale, Alt from the centre (P)"
            } else {
                "For a linked glyph: move, turn and scale the glyph it's drawn from"
            })
            .on_click(cx.listener(|this, _, _, cx| this.glyph_tool(GlyphTool::Parent, cx)));
        let reference = Button::new("glyph-reference")
            .label("Picture")
            .small()
            .outline()
            .selected(tool == GlyphTool::Reference)
            .disabled(!has_reference)
            .tooltip(if has_reference {
                "Move, turn and scale the reference picture: drag it, its corners or the round handle; Shift for 15° turns or a free scale, Alt from the centre (R)"
            } else {
                "Give the glyph a reference picture (in the panel on the right) to move it about"
            })
            .on_click(cx.listener(|this, _, _, cx| this.glyph_tool(GlyphTool::Reference, cx)));
        let has_pick = !self.glyphs.picked.is_empty() || self.glyphs.picked_segment.is_some();
        let closed = self.picked_stroke().and_then(|s| self.glyphs.current()?.ok()?.get(s).map(|stroke| stroke.closed)).unwrap_or(false);
        let curve = self.glyphs.picked_segment.map(|_| {
            h_flex()
                .gap_1()
                .child(div().text_xs().text_color(muted).child("Curve:"))
                .child(Button::new("curve-line").label("Line").xsmall().tooltip("Make the picked curve a straight line").on_click(cx.listener(|this, _, _, cx| this.convert_picked(gp::Kind::L, cx))))
                .child(Button::new("curve-quad").label("Quad").xsmall().tooltip("Make the picked curve a quadratic").on_click(cx.listener(|this, _, _, cx| this.convert_picked(gp::Kind::Q, cx))))
                .child(Button::new("curve-cubic").label("Cubic").xsmall().tooltip("Make the picked curve a cubic").on_click(cx.listener(|this, _, _, cx| this.convert_picked(gp::Kind::C, cx))))
                .child(Button::new("curve-split").label("Split").xsmall().tooltip("Add a point halfway along the picked curve (or double-click a curve)").on_click(cx.listener(|this, _, _, cx| this.split_picked(cx))))
        });
        let separator = || div().w(px(1.)).h(px(18.)).bg(border);
        let snap = self.glyphs.snap;
        let onion = self.glyphs.onion;
        let show_reference = self.glyphs.show_reference;
        let (undo, redo) = (self.history.undo_label().map(str::to_string), self.history.redo_label().map(str::to_string));
        h_flex()
            .flex_wrap()
            .min_h(px(40.))
            .px_2()
            .py_1()
            .gap_2()
            .border_b_1()
            .border_color(border)
            .bg(background)
            .child(Button::new("glyph-back").label("← Page").small().ghost().tooltip("Back to the page").on_click(cx.listener(|this, _, window, cx| {
                this.glyphs.showing = false;
                window.focus(&this.page_focus, cx);
                cx.notify();
            })))
            .child(tools)
            .child(separator())
            .child(parent)
            .child(reference)
            .child(separator())
            .children(curve)
            .child(Button::new("stroke-close").label(if closed { "Open" } else { "Close" }).xsmall().disabled(!has_pick).tooltip("Close the picked stroke back to its start, or open it").on_click(cx.listener(|this, _, _, cx| this.toggle_closed(cx))))
            .child(Button::new("stroke-reverse").label("Reverse").xsmall().disabled(!has_pick).tooltip("Draw the picked stroke the other way (pressure and pooling follow the pen)").on_click(cx.listener(|this, _, _, cx| this.reverse_picked(cx))))
            .child(Button::new("picked-delete").label("Delete").xsmall().disabled(!has_pick).tooltip("Delete what's picked (Delete)").on_click(cx.listener(|this, _, _, cx| this.delete_picked(cx))))
            .child(separator())
            .child(Button::new("glyph-undo").label("Undo").xsmall().disabled(undo.is_none()).tooltip(undo.map_or("Undo (⌘Z)".to_string(), |l| format!("Undo {} (⌘Z)", l))).on_click(cx.listener(|this, _, window, cx| this.undo(&crate::objects::Undo, window, cx))))
            .child(Button::new("glyph-redo").label("Redo").xsmall().disabled(redo.is_none()).tooltip(redo.map_or("Redo (⇧⌘Z)".to_string(), |l| format!("Redo {} (⇧⌘Z)", l))).on_click(cx.listener(|this, _, window, cx| this.redo(&crate::objects::Redo, window, cx))))
            .child(separator())
            .child(Checkbox::new("glyph-snap").label("Snap").checked(snap).small().tooltip("Snap points to a 0.05 grid (hold Alt not to)").on_click(cx.listener(|this, checked: &bool, _, cx| {
                this.glyphs.snap = *checked;
                cx.notify();
            })))
            .child(Checkbox::new("glyph-onion").label("Variants").checked(onion).small().tooltip("Show the glyph's other variants faintly").on_click(cx.listener(|this, checked: &bool, _, cx| {
                this.glyphs.onion = *checked;
                cx.notify();
            })))
            .child(Checkbox::new("glyph-show-reference").label("Picture").checked(show_reference).small().tooltip("Show the glyph's reference picture behind it").on_click(cx.listener(|this, checked: &bool, _, cx| {
                this.glyphs.show_reference = *checked;
                cx.notify();
            })))
            .child(div().flex_1())
            .child(
                h_flex()
                    .gap_1()
                    .child(Button::new("glyph-zoom-out").label("−").ghost().small().tooltip("Zoom out").on_click(cx.listener(|this, _, _, cx| {
                        this.glyphs.canvas.zoom(1.0 / 1.25);
                        cx.notify();
                    })))
                    .child(Button::new("glyph-fit").label("Fit").ghost().small().tooltip("Fit the glyph (F)").on_click(cx.listener(|this, _, _, cx| {
                        this.glyphs.canvas.fit_wanted = true;
                        cx.notify();
                    })))
                    .child(Button::new("glyph-zoom-in").label("+").ghost().small().tooltip("Zoom in").on_click(cx.listener(|this, _, _, cx| {
                        this.glyphs.canvas.zoom(1.25);
                        cx.notify();
                    }))),
            )
    }

    /// Text set in the open glyphset, as journals set it.
    fn glyph_preview_panel(&self, cx: &mut Context<Editor>) -> impl IntoElement {
        let theme = cx.theme();
        let (border, muted, danger, warning) = (theme.border, theme.muted_foreground, theme.danger, theme.warning);
        let scale_factor = self.view.scale_factor.max(1.0);
        let picture = self.glyphs.preview.clone().map(|image| {
            let size = image.size(0);
            let (w, h) = (size.width.0 as f32 / scale_factor, size.height.0 as f32 / scale_factor);
            img(image).w(px(w)).h(px(h)).flex_none().when(self.glyphs.preview_busy, |d| d.opacity(0.6))
        });
        let wrong = self.glyphs.font().is_some_and(|f| self.glyphs.problems.iter().any(|p| p.font == f.name)) || self.glyphs.engine_problem.is_some();
        v_flex()
            .flex_none()
            .h(px(230.))
            .border_t_1()
            .border_color(border)
            .p_2()
            .gap_1()
            .child(
                h_flex()
                    .gap_2()
                    .items_start()
                    .child(div().flex_1().child(Textarea::new(&self.glyphs.preview_text).small()))
                    .child(h_flex().gap_1().child(div().text_xs().text_color(muted).child("Size")).child(div().w(px(56.)).child(Input::new(&self.glyphs.preview_size).xsmall())))
                    .child(
                        h_flex()
                            .id("preview-seed")
                            .gap_1()
                            .tooltip(|window, cx| gpui_kit::component::tooltip::Tooltip::new("Which variants are picked: a journal's seed(n)").build(window, cx))
                            .child(div().text_xs().text_color(muted).child("Seed"))
                            .child(div().w(px(56.)).child(Input::new(&self.glyphs.preview_seed).xsmall())),
                    )
                    .child(Button::new("preview-reroll").label("Reroll").xsmall().tooltip("Pick other variants").on_click(cx.listener(|this, _, window, cx| this.reroll_preview(window, cx)))),
            )
            .when(wrong, |panel| panel.child(div().text_xs().text_color(warning).child("The glyphset has something wrong with it: this is its last good version.")))
            .children(self.glyphs.preview_missing.clone().map(|missing| div().text_xs().text_color(warning).child(format!("No glyph for {}", missing))))
            .children(self.glyphs.preview_error.clone().map(|err| div().text_xs().text_color(danger).whitespace_normal().child(err)))
            .child(div().id("glyph-preview-image").flex_1().min_h_0().overflow_scroll().rounded_md().bg(white()).p_2().children(picture))
    }
}

/// An ellipse from `centre` out to `to`; a circle with `circle`.
fn ellipse_for(centre: Pt, to: Pt, circle: bool) -> gp::Stroke {
    let (mut rx, mut ry) = ((to.x - centre.x).abs(), (to.y - centre.y).abs());
    if circle {
        rx = rx.max(ry);
        ry = rx;
    }
    gp::ellipse(centre.x, centre.y, rx.max(0.01), ry.max(0.01), -90.0)
}

#[cfg(test)]
mod tests {
    use super::*;
    // gpui_kit's glob brings gpui's test macro; the built-in one is meant.
    use std::prelude::v1::test;

    #[test]
    fn a_corner_drag_scales_from_the_opposite_corner() {
        let frame = [pt(0.0, 0.0), pt(1.0, 0.0), pt(1.0, 1.0), pt(0.0, 1.0)];
        let t = corner_gesture(&frame, 2, pt(2.0, 2.0), true, false).expect("a map");
        let far = file::apply(&t, pt(1.0, 1.0));
        assert!((far.x - 2.0).abs() < 1e-9 && (far.y - 2.0).abs() < 1e-9);
        let near = file::apply(&t, pt(0.0, 0.0));
        assert!(near.x.abs() < 1e-9 && near.y.abs() < 1e-9);
        // Each way as far as the pointer is, unless uniform.
        let t = corner_gesture(&frame, 2, pt(3.0, 2.0), false, false).expect("a map");
        let far = file::apply(&t, pt(1.0, 1.0));
        assert!((far.x - 3.0).abs() < 1e-9 && (far.y - 2.0).abs() < 1e-9);
        // From the centre.
        let t = corner_gesture(&frame, 2, pt(1.5, 1.5), true, true).expect("a map");
        let mid = file::apply(&t, pt(0.5, 0.5));
        assert!((mid.x - 0.5).abs() < 1e-9 && (mid.y - 0.5).abs() < 1e-9);
    }

    #[test]
    fn a_reference_is_warped_where_it_is_placed() {
        let mut picture = RgbaImage::new(4, 2);
        for p in picture.pixels_mut() {
            *p = image::Rgba([200, 100, 50, 255]);
        }
        let (image, rect) = warp_reference(&picture, &file::IDENTITY, 0.5).expect("an image");
        // Fitted in -1..1: twice as wide as high.
        assert!((rect[2] - 2.0).abs() < 1e-6 && (rect[3] - 1.0).abs() < 1e-6, "{:?}", rect);
        let middle = image.get_pixel(image.width() / 2, image.height() / 2);
        assert_eq!(middle.0, [50, 100, 200, 128]);
        // Turned a quarter: as high as it was wide.
        let (_, rect) = warp_reference(&picture, &file::rotate(90.0), 1.0).expect("an image");
        assert!((rect[2] - 1.0).abs() < 0.01 && (rect[3] - 2.0).abs() < 0.01, "{:?}", rect);
    }
}
