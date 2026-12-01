//! The page view: the page's rasters drawn where the page is, zoomed and
//! panned. A raster of the whole page sits under a sharper one of the part
//! on screen; each is drawn over the part of the page it covers, so an old
//! one stays lined up, scaled, until its replacement comes.

use std::cell::Cell;
use std::rc::Rc;
use std::sync::Arc;

use gpui_kit::*;

use crate::select::Keys;

/// The fewest and most logical pixels per page unit.
pub const MIN_ZOOM: f32 = 0.02;
pub const MAX_ZOOM: f32 = 64.0;
/// Room left round a fitted page, in logical pixels.
const FIT_MARGIN: f32 = 24.0;

/// A raster on screen.
#[derive(Clone)]
pub struct Shown {
    pub image: Arc<RenderImage>,
    /// The part of the page it covers, `[x, y, width, height]`.
    pub rect: [f32; 4],
    pub px_per_unit: f32,
    /// The part of the page it was made of, if it's of a part: it hides
    /// the coarser raster there, which is placed to its own pixels, so it
    /// would show a little off round the ink.
    pub covers: Option<[f32; 4]>,
    /// The run it's of.
    pub generation: u64,
}

pub struct PageView {
    /// Logical pixels per page unit.
    pub zoom: f32,
    /// Where the page's origin is from the view's top left, in logical
    /// pixels.
    pub pan: [f32; 2],
    /// Whether the page fits the view, so it's fitted again as the view
    /// changes size.
    pub fitted: bool,
    /// The view's bounds when it was last laid out.
    pub bounds: Rc<Cell<Bounds<Pixels>>>,
    /// The view's size when the page was last fitted.
    fitted_to: [f32; 2],
    pub scale_factor: f32,
    pub whole: Option<Shown>,
    pub visible: Option<Shown>,
    /// Images no longer shown, to be dropped from gpui's atlas.
    pub retired: Vec<Arc<RenderImage>>,
    /// Bumped at each change of zoom or pan, so a raster of the part on
    /// screen is asked for once it settles.
    pub epoch: u64,
}

impl PageView {
    pub fn new() -> Self {
        PageView {
            zoom: 0.5,
            pan: [FIT_MARGIN, FIT_MARGIN],
            fitted: true,
            bounds: Rc::new(Cell::new(Bounds::default())),
            fitted_to: [0.0, 0.0],
            scale_factor: 2.0,
            whole: None,
            visible: None,
            retired: Vec::new(),
            epoch: 0,
        }
    }

    /// The view's size, in logical pixels.
    pub fn size(&self) -> [f32; 2] {
        let size = self.bounds.get().size;
        [f32::from(size.width), f32::from(size.height)]
    }

    /// Zoom and pan so `extent` fills the view.
    pub fn fit(&mut self, extent: [f32; 4]) {
        let [w, h] = self.size();
        let [_, _, ew, eh] = extent;
        if w <= 0.0 || h <= 0.0 || ew <= 0.0 || eh <= 0.0 {
            return;
        }
        self.zoom = fit_zoom(extent, [w, h]);
        self.pan = [w / 2.0 - (extent[0] + ew / 2.0) * self.zoom, h / 2.0 - (extent[1] + eh / 2.0) * self.zoom];
        self.fitted = true;
        self.fitted_to = [w, h];
        self.epoch += 1;
    }

    /// Fit `extent` again if the page is fitted and the view has changed
    /// size since; whether it did.
    pub fn refit(&mut self, extent: Option<[f32; 4]>) -> bool {
        let size = self.size();
        match extent {
            Some(extent) if self.fitted && size != self.fitted_to && size[0] > 0.0 => {
                self.fit(extent);
                true
            }
            _ => false,
        }
    }

    /// Zoom by `factor` about `at`, a point in the view.
    pub fn zoom_about(&mut self, factor: f32, at: [f32; 2]) {
        let zoom = (self.zoom * factor).clamp(MIN_ZOOM, MAX_ZOOM);
        let q = self.to_page(at);
        self.zoom = zoom;
        self.pan = [at[0] - q[0] * zoom, at[1] - q[1] * zoom];
        self.fitted = false;
        self.epoch += 1;
    }

    /// Zoom to `zoom` about the view's middle.
    pub fn zoom_to(&mut self, zoom: f32) {
        let [w, h] = self.size();
        self.zoom_about(zoom / self.zoom, [w / 2.0, h / 2.0]);
    }

    pub fn pan_by(&mut self, dx: f32, dy: f32) {
        self.pan = [self.pan[0] + dx, self.pan[1] + dy];
        self.fitted = false;
        self.epoch += 1;
    }

    /// A point in the view (logical pixels from its top left) on the page.
    pub fn to_page(&self, p: [f32; 2]) -> [f32; 2] {
        [(p[0] - self.pan[0]) / self.zoom, (p[1] - self.pan[1]) / self.zoom]
    }

    /// A point on the page in the window, in logical pixels.
    pub fn to_window(&self, q: [f32; 2]) -> Point<Pixels> {
        let origin = self.bounds.get().origin;
        point(origin.x + px(self.pan[0] + q[0] * self.zoom), origin.y + px(self.pan[1] + q[1] * self.zoom))
    }

    /// A window position, in the view.
    pub fn in_view(&self, position: Point<Pixels>) -> [f32; 2] {
        let origin = self.bounds.get().origin;
        [f32::from(position.x - origin.x), f32::from(position.y - origin.y)]
    }

    /// The part of `extent` on screen, in page units.
    pub fn on_screen(&self, extent: [f32; 4]) -> Option<[f32; 4]> {
        let [w, h] = self.size();
        let [x0, y0] = self.to_page([0.0, 0.0]);
        let [x1, y1] = self.to_page([w, h]);
        let (left, top) = (x0.max(extent[0]), y0.max(extent[1]));
        let (right, bottom) = (x1.min(extent[0] + extent[2]), y1.min(extent[1] + extent[3]));
        (right > left && bottom > top).then(|| [left, top, right - left, bottom - top])
    }

    /// The pixels per page unit the whole page's raster is made at: the
    /// screen's, fitted, but no more than `MAX_SIDE` pixels along its
    /// longer side.
    pub fn whole_px_per_unit(&self, extent: [f32; 4]) -> f32 {
        const MAX_SIDE: f32 = 4096.0;
        let fitted = fit_zoom(extent, self.size()) * self.scale_factor;
        fitted.min(MAX_SIDE / extent[2].max(extent[3]).max(1.0)).max(0.01)
    }

    /// Show `shown` as the raster of the whole page, or of the part on
    /// screen.
    pub fn show(&mut self, whole: bool, shown: Shown) {
        let slot = if whole { &mut self.whole } else { &mut self.visible };
        if let Some(old) = slot.replace(shown) {
            self.retired.push(old.image);
        }
    }

    /// Stop showing the sharper raster (it's of a page or a zoom no longer
    /// on screen), or both.
    pub fn drop_visible(&mut self) {
        if let Some(old) = self.visible.take() {
            self.retired.push(old.image);
        }
    }

    pub fn clear(&mut self) {
        self.drop_visible();
        if let Some(old) = self.whole.take() {
            self.retired.push(old.image);
        }
    }

    /// The element that draws it: the view's background, the sheet (the
    /// page's set size, if it has one), and the rasters, or `instead` (a
    /// Darkly render) in their place, then `marks` over them. What the
    /// pointer does over it goes to `input`, and it shows `cursor`.
    pub fn element(&self, sheet: Option<[f32; 4]>, colors: ViewColors, instead: Option<Vec<Shown>>, marks: Vec<Mark>, cursor: CursorStyle, input: Rc<dyn Fn(&Pointer, &mut Window, &mut App)>) -> impl IntoElement {
        let (zoom, pan) = (self.zoom, self.pan);
        let layers: Vec<Shown> = instead.unwrap_or_else(|| self.whole.iter().chain(self.visible.iter()).cloned().collect());
        let cell = self.bounds.clone();
        canvas(
            move |bounds, window, _| {
                // Laid out at a new size: draw again, so the page can fit it.
                if cell.get() != bounds {
                    cell.set(bounds);
                    window.refresh();
                }
                window.insert_hitbox(bounds, HitboxBehavior::Normal)
            },
            move |bounds, hitbox, window, _| {
                let origin = bounds.origin;
                let place = |rect: [f32; 4]| Bounds {
                    origin: point(origin.x + px(pan[0] + rect[0] * zoom), origin.y + px(pan[1] + rect[1] * zoom)),
                    size: size(px(rect[2] * zoom), px(rect[3] * zoom)),
                };
                let at = move |q: [f32; 2]| point(origin.x + px(pan[0] + q[0] * zoom), origin.y + px(pan[1] + q[1] * zoom));
                let in_view = move |position: Point<Pixels>| [f32::from(position.x - origin.x), f32::from(position.y - origin.y)];
                window.set_cursor_style(cursor, &hitbox);
                {
                    let (input, hitbox) = (input.clone(), hitbox.clone());
                    window.on_mouse_event(move |event: &MouseDownEvent, phase, window, cx| {
                        if phase == DispatchPhase::Bubble && event.button == MouseButton::Left && hitbox.is_hovered(window) {
                            input(&Pointer::Down { at: in_view(event.position), keys: keys(&event.modifiers), clicks: event.click_count }, window, cx);
                        }
                    });
                }
                {
                    let input = input.clone();
                    window.on_mouse_event(move |event: &MouseMoveEvent, phase, window, cx| {
                        if phase == DispatchPhase::Bubble {
                            input(&Pointer::Move { at: in_view(event.position), keys: keys(&event.modifiers), pressed: event.pressed_button == Some(MouseButton::Left) }, window, cx);
                        }
                    });
                }
                {
                    let input = input.clone();
                    window.on_mouse_event(move |event: &MouseUpEvent, phase, window, cx| {
                        if phase == DispatchPhase::Bubble && event.button == MouseButton::Left {
                            input(&Pointer::Up { at: in_view(event.position), keys: keys(&event.modifiers) }, window, cx);
                        }
                    });
                }
                window.with_content_mask(Some(ContentMask { bounds }), |window| {
                    window.paint_quad(fill(bounds, colors.background));
                    if let Some(sheet) = sheet {
                        let at = place(sheet);
                        let shadow = Bounds { origin: point(at.origin.x + px(2.0), at.origin.y + px(3.0)), size: at.size };
                        window.paint_quad(fill(shadow, colors.shadow));
                        window.paint_quad(fill(at, colors.sheet));
                    }
                    for shown in &layers {
                        if let Some(covers) = shown.covers {
                            window.paint_quad(fill(place(covers), colors.sheet));
                        }
                        let _ = window.paint_image(bounds, place(shown.rect), Corners::default(), shown.image.clone(), 0, false);
                    }
                    for mark in &marks {
                        mark.paint(&at, window);
                    }
                });
            },
        )
        .size_full()
    }
}

fn keys(modifiers: &Modifiers) -> Keys {
    Keys { shift: modifiers.shift, alt: modifiers.alt, cmd: modifiers.platform }
}

/// What the pointer did over the page view, where in the view (logical
/// pixels from its top left).
#[derive(Clone, Debug)]
pub enum Pointer {
    Down { at: [f32; 2], keys: Keys, clicks: usize },
    Move { at: [f32; 2], keys: Keys, pressed: bool },
    Up { at: [f32; 2], keys: Keys },
}

/// Something drawn over the page: outlines and grips, in page units.
#[derive(Clone, Debug)]
pub enum Mark {
    /// A line through `points`, closed or not, `width` logical pixels wide.
    Line { points: Vec<[f32; 2]>, closed: bool, color: Hsla, width: f32 },
    /// A grip: a square of `size` logical pixels about `at`, filled, with
    /// a border.
    Grip { at: [f32; 2], size: f32, fill: Hsla, border: Hsla },
    /// A box, filled.
    Box { rect: [f32; 4], fill: Hsla, border: Hsla },
    /// A round grip, `radius` logical pixels about `at`: a curve's handle.
    Dot { at: [f32; 2], radius: f32, fill: Hsla, border: Hsla },
    /// Text that doesn't fit, at its frame's corner: a red box with a
    /// plus in it.
    Overflow { at: [f32; 2] },
    /// A red flag at a frame's corner: a glyph whose reshaping was
    /// dropped.
    Flag { at: [f32; 2] },
}

impl Mark {
    fn paint(&self, at: &impl Fn([f32; 2]) -> Point<Pixels>, window: &mut Window) {
        match self {
            Mark::Line { points, closed, color, width } => {
                if points.len() < 2 {
                    return;
                }
                let mut path = PathBuilder::stroke(px(*width));
                path.move_to(at(points[0]));
                for q in &points[1..] {
                    path.line_to(at(*q));
                }
                if *closed {
                    path.close();
                }
                if let Ok(path) = path.build() {
                    window.paint_path(path, *color);
                }
            }
            Mark::Grip { at: q, size: side, fill: inside, border } => {
                let middle = at(*q);
                let half = px(side / 2.0);
                let square = Bounds { origin: point(middle.x - half, middle.y - half), size: size(px(*side), px(*side)) };
                window.paint_quad(quad(square, Corners::default(), *inside, Edges::all(px(1.0)), *border, BorderStyle::default()));
            }
            Mark::Overflow { at: q } => {
                let middle = at(*q);
                let red = hsla(0.0, 0.85, 0.48, 1.0);
                let half = px(5.0);
                let square = Bounds { origin: point(middle.x - half, middle.y - half), size: size(px(10.0), px(10.0)) };
                window.paint_quad(quad(square, Corners::default(), white(), Edges::all(px(1.0)), red, BorderStyle::default()));
                for (a, b) in [((-3.0, 0.0), (3.0, 0.0)), ((0.0, -3.0), (0.0, 3.0))] {
                    let mut plus = PathBuilder::stroke(px(1.2));
                    plus.move_to(point(middle.x + px(a.0), middle.y + px(a.1)));
                    plus.line_to(point(middle.x + px(b.0), middle.y + px(b.1)));
                    if let Ok(plus) = plus.build() {
                        window.paint_path(plus, red);
                    }
                }
            }
            Mark::Flag { at: q } => {
                let foot = at(*q);
                let red = hsla(0.0, 0.85, 0.48, 1.0);
                let top = point(foot.x, foot.y - px(15.0));
                let mut pole = PathBuilder::stroke(px(1.5));
                pole.move_to(foot);
                pole.line_to(top);
                if let Ok(pole) = pole.build() {
                    window.paint_path(pole, red);
                }
                let mut flag = PathBuilder::fill();
                flag.move_to(top);
                flag.line_to(point(top.x + px(10.0), top.y + px(3.5)));
                flag.line_to(point(top.x, top.y + px(7.0)));
                flag.close();
                if let Ok(flag) = flag.build() {
                    window.paint_path(flag, red);
                }
            }
            Mark::Dot { at: q, radius, fill: inside, border } => {
                let middle = at(*q);
                let r = px(*radius);
                let round = Bounds { origin: point(middle.x - r, middle.y - r), size: size(r * 2.0, r * 2.0) };
                window.paint_quad(quad(round, Corners::all(r), *inside, Edges::all(px(1.0)), *border, BorderStyle::default()));
            }
            Mark::Box { rect, fill: inside, border } => {
                let (a, b) = (at([rect[0], rect[1]]), at([rect[0] + rect[2], rect[1] + rect[3]]));
                let square = Bounds { origin: point(a.x.min(b.x), a.y.min(b.y)), size: size((b.x - a.x).abs(), (b.y - a.y).abs()) };
                window.paint_quad(quad(square, Corners::default(), *inside, Edges::all(px(1.0)), *border, BorderStyle::default()));
            }
        }
    }
}

/// What the view is drawn in.
#[derive(Clone, Copy)]
pub struct ViewColors {
    pub background: Hsla,
    pub sheet: Hsla,
    pub shadow: Hsla,
}

fn fit_zoom(extent: [f32; 4], view: [f32; 2]) -> f32 {
    let room = [(view[0] - 2.0 * FIT_MARGIN).max(1.0), (view[1] - 2.0 * FIT_MARGIN).max(1.0)];
    (room[0] / extent[2].max(1e-3)).min(room[1] / extent[3].max(1e-3)).clamp(MIN_ZOOM, MAX_ZOOM)
}

/// An image the worker made (BGRA, as gpui takes it) for gpui to draw.
pub fn render_image(image: image::RgbaImage) -> Arc<RenderImage> {
    Arc::new(RenderImage::new(vec![image::Frame::new(image)]))
}
