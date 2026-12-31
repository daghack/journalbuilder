//! The journal entry and its pages, as rhai scripts build them.

use std::rc::Rc;
use rhai::{CustomType, Dynamic, Engine, EvalAltResult, ImmutableString, Map, NativeCallContext, TypeBuilder};

use super::options::{apply_props, check_keys, number};
use super::{Canvas, CanvasData, RhaiResult, Vec2};
use parry2d::bounding_volume::{Aabb, BoundingVolume};
use parry2d::math::Vec2 as PVec;
use crate::journal::canvas::Canvas as JournalCanvas;
use crate::journal::canvas::{parse_color, SvgStyle, Frame};
use crate::journal::damage::Effect;
use crate::journal::parchment::Paper;
use crate::journal::stable_hash;

#[derive(Debug, Default, Clone, CustomType)]
#[rhai_type(extra = Self::build_extra)]
pub struct Entry {
    #[rhai_type(skip)]
    pub(super) pages: Vec<Page>,
}

impl Entry {
    /// The entry with its pages that don't say what they're drawn on drawn
    /// on `paper` (the journal's).
    pub(super) fn on_paper(mut self, paper: Option<Paper>) -> Entry {
        if let Some(paper) = paper {
            for page in &mut self.pages {
                page.default_paper(paper);
            }
        }
        self
    }
    pub(super) fn add_page(&mut self, page: Page) -> Result<(), Box<EvalAltResult>> {
        let label = page.label(self.pages.len());
        if self.pages.iter().enumerate().any(|(i, p)| p.label(i) == label) {
            return Err(format!("journal_entry.add: the entry already has a page named '{}'", label).into());
        }
        self.pages.push(page);
        Ok(())
    }
    /// `journal_entry.add(pages)`, such as a split page's tiles.
    fn add_pages(&mut self, pages: rhai::Array) -> Result<(), Box<EvalAltResult>> {
        for (i, page) in pages.into_iter().enumerate() {
            let type_name = page.type_name();
            let page = page.try_cast::<Page>()
                .ok_or_else(|| format!("journal_entry.add: item {} is a {}, not a page", i, type_name))?;
            self.add_page(page)?;
        }
        Ok(())
    }
    fn build_extra(builder: &mut TypeBuilder<Self>) {
        builder
            .with_fn("add", Self::add_page)
            .with_fn("add", Self::add_pages);
    }
    pub fn page_count(&self) -> usize {
        self.pages.len()
    }
    /// `page/canvas` labels of the canvases that have nothing on them, which
    /// publishing skips.
    pub fn empty_canvases(&self) -> Vec<String> {
        self.pages.iter().enumerate().flat_map(|(i, page)| {
            page.canvases.iter().enumerate()
                .filter(|(_, canvas)| canvas.strokes.is_empty() && canvas.frame.is_none())
                .map(move |(c, canvas)| format!("{}/{}", page.label(i), canvas.label(c)))
        }).collect()
    }
    /// The index of a page given by index or by name (its output label).
    pub fn page_index(&self, page: &str) -> Result<usize, String> {
        let labels: Vec<String> = self.pages.iter().enumerate().map(|(i, p)| p.label(i)).collect();
        let found = match page.parse::<usize>() {
            Ok(index) => Some(index).filter(|&i| i < labels.len()),
            Err(_) => labels.iter().position(|label| label == page),
        };
        found.ok_or_else(|| match labels.len() {
            0 => format!("page '{}' doesn't exist; the journal has no pages", page),
            n => format!("page '{}' doesn't exist; pages are 0-{}: {}", page, n - 1, labels.join(", ")),
        })
    }
    /// Render only the region from `min` to `max` of every page.
    pub fn crop(&mut self, min: PVec, max: PVec) {
        for page in &mut self.pages {
            page.crop_to(Aabb::new(min, max));
        }
    }
    /// Pages to publish with their original indices: all of them, or only
    /// those listed in `only`.
    pub fn selected_pages<'a>(&'a self, only: Option<&'a [usize]>) -> impl Iterator<Item = (usize, &'a Page)> + 'a {
        self.pages.iter().enumerate()
            .filter(move |(i, _)| only.is_none_or(|pages| pages.contains(i)))
    }
    /// Those pages, finished (see `Page::finished`).
    pub fn finished(&self, only: Option<&[usize]>) -> Vec<FinishedPage> {
        self.selected_pages(only).map(|(i, page)| page.finished(i)).collect()
    }
}

/// A page as it's rendered: all that takes, and nothing that's the
/// script's, so a page can be rendered on another thread than its script
/// ran on.
#[derive(Debug, Clone)]
pub struct FinishedPage {
    /// Its name in output (see `Page::label`).
    pub label: String,
    /// Its canvases, with their names in output (see
    /// `Page::rendered_canvases`).
    pub canvases: Vec<(String, JournalCanvas)>,
    /// How its SVG output is styled; `None` for plain strokes.
    pub svg_style: Option<SvgStyle>,
    /// What's happened to it, in order.
    pub effects: Vec<Effect>,
    /// What it's drawn on, when it's rendered on paper; `None` for
    /// parchment.
    pub paper: Option<Paper>,
    /// The page it's drawn on instead, when it's rendered on paper: as big
    /// as this one, and cut to the same part of itself.
    pub over: Option<Box<FinishedPage>>,
    /// What shows behind it, when it's rendered on paper, where its paper's
    /// gone (straight sRGB); `None` for nothing.
    pub background: Option<[u8; 4]>,
}

impl FinishedPage {
    /// How many canvases there are on it and on the page it's drawn on.
    pub fn canvas_count(&self) -> usize {
        self.canvases.len() + self.over.as_ref().map_or(0, |over| over.canvas_count())
    }
    /// The whole page's region, in canvas units, whatever tile of it this
    /// is. `None` if there's nothing to render.
    pub fn region(&self) -> Option<Aabb> {
        self.canvases.iter().map(|(_, canvas)| canvas.region()).reduce(|a, b| a.merged(&b))
    }
}

/// Names become file names, so they're limited to letters, digits, `_`,
/// `-` and `.` (not leading).
pub(super) fn check_name(caller: &str, name: Dynamic) -> Result<String, Box<EvalAltResult>> {
    let name = name.into_immutable_string()
        .map_err(|type_name| -> Box<EvalAltResult> { format!("{}: a name must be a string, got {}", caller, type_name).into() })?;
    let ok = !name.is_empty() && !name.starts_with('.')
        && name.chars().all(|c| c.is_ascii_alphanumeric() || "_-.".contains(c));
    if ok {
        Ok(name.to_string())
    } else {
        Err(format!("{}: invalid name '{}'; use letters, digits, '_', '-' and '.' (not first)", caller, name).into())
    }
}


/// What `new_page` takes, as the page's properties.
const PAGE_PROPS: [&str; 6] = ["name", "size", "margin", "svg_style", "paper", "background"];

/// What a page is drawn on.
#[derive(Debug, Clone)]
pub(super) enum Ground {
    Paper(Paper),
    /// Another page, as it was when it was given: its ink, its own paper
    /// and what's happened to it are all this one's paper.
    Page(Rc<Page>),
}

const SVG_STYLE_KEYS: [&str; 4] = ["roughness", "point_sample_distance", "trail_off_percent", "noise_amplitude"];

#[derive(Debug, Clone, CustomType)]
#[rhai_type(extra = Self::build_extra)]
pub struct Page {
    #[rhai_type(skip)]
    pub(super) canvases: Vec<CanvasData>,
    /// Output files are named after this, or `page_{index}` without one.
    #[rhai_type(skip)]
    pub(super) name: Option<String>,
    /// `None` draws the SVG output as simple strokes.
    #[rhai_type(skip)]
    pub(super) svg_style: Option<SvgStyle>,
    /// Space around each canvas's strokes, in canvas units; `None` for the
    /// default (see `margin_for`).
    #[rhai_type(skip)]
    pub(super) margin: Option<f64>,
    /// A set size (`page.size`): the page is the region from the origin to
    /// this, its canvases cut off at its edges. `None` for as big as its
    /// strokes.
    #[rhai_type(skip)]
    pub(super) size: Option<PVec>,
    /// The part of the page to render, if not all of it (journalbuild's
    /// `--crop`).
    #[rhai_type(skip)]
    pub(super) crop: Option<Aabb>,
    /// What's happened to it (`page.add(effect)`), in order, worked on its
    /// pixels.
    #[rhai_type(skip)]
    pub(super) effects: Vec<Effect>,
    /// What it's drawn on, when it's rendered on paper; `None` for the
    /// journal's (journal.json's `paper`), or parchment.
    #[rhai_type(skip)]
    pub(super) paper: Option<Ground>,
    /// The colour behind it where its paper's gone, as it was given and as
    /// it's drawn; `None` for nothing, left transparent.
    #[rhai_type(skip)]
    pub(super) background: Option<(ImmutableString, [u8; 4])>,
}

impl Default for Page {
    fn default() -> Self {
        Page {
            canvases: Vec::new(),
            name: None,
            svg_style: Some(SvgStyle::DEFAULT),
            margin: None,
            size: None,
            crop: None,
            effects: Vec::new(),
            paper: None,
            background: None,
        }
    }
}

impl Page {
    /// `page.add(canvas)` adds a copy of the canvas as it is now, and
    /// returns the page, so `new_page(#{ ... }).add(canvas)` chains.
    pub fn add_canvas(&mut self, canvas: Canvas) -> Result<Page, Box<EvalAltResult>> {
        let canvas = canvas.get();
        let label = canvas.label(self.canvases.len());
        if self.canvases.iter().enumerate().any(|(i, c)| c.label(i) == label) {
            return Err(format!("page.add: the page already has a canvas named '{}'", label).into());
        }
        self.canvases.push(canvas);
        Ok(self.clone())
    }
    /// `page.add(effect)`: it happens to the page, over all its canvases,
    /// after what's been added already, and the page is returned.
    pub fn add_effect(&mut self, effect: Effect) -> Page {
        self.effects.push(effect);
        self.clone()
    }
    pub fn canvases(&self) -> &Vec<CanvasData> {
        &self.canvases
    }
    /// The canvases with something to render, as they're rendered (see
    /// `render_canvas`), with their names in output.
    pub fn rendered_canvases(&self) -> impl Iterator<Item = (String, JournalCanvas)> + '_ {
        self.canvases.iter().enumerate()
            .filter_map(|(i, canvas)| self.render_canvas(canvas).map(|rendered| (canvas.label(i), rendered)))
    }
    /// The page as it's rendered, being page `index` of its entry.
    pub fn finished(&self, index: usize) -> FinishedPage {
        self.finished_as(self.label(index))
    }
    fn finished_as(&self, label: String) -> FinishedPage {
        let (paper, over) = match &self.paper {
            None => (None, None),
            Some(Ground::Paper(paper)) => (Some(*paper), None),
            Some(Ground::Page(under)) => (None, Some(Box::new(under.finished_as(under.label_under(&label))))),
        };
        FinishedPage {
            label,
            canvases: self.rendered_canvases().collect(),
            svg_style: self.svg_style.clone(),
            effects: self.effects.clone(),
            paper,
            over,
            background: self.background.as_ref().map(|(_, colour)| *colour),
        }
    }
    /// Its name as the paper of the page named `over`: its own, so its
    /// paper's the sheet it is when it's rendered by itself.
    fn label_under(&self, over: &str) -> String {
        self.name.clone().unwrap_or_else(|| format!("{}_paper", over))
    }
    /// Drawn on `paper` if it doesn't say what it's drawn on, and so the
    /// page it's drawn on.
    fn default_paper(&mut self, paper: Paper) {
        match &mut self.paper {
            None => self.paper = Some(Ground::Paper(paper)),
            Some(Ground::Paper(_)) => {}
            Some(Ground::Page(under)) => Rc::make_mut(under).default_paper(paper),
        }
    }
    /// Render only `region` of it, and of the page it's drawn on.
    fn crop_to(&mut self, region: Aabb) {
        self.crop = Some(region);
        if let Some(Ground::Page(under)) = &mut self.paper {
            Rc::make_mut(under).crop_to(region);
        }
    }
    /// The region it's set to, whatever's drawn on it: its size, or what a
    /// typeset page is framed to. `None` for as big as its strokes.
    fn own_region(&self) -> Option<Aabb> {
        self.size.map(|size| Aabb::new(PVec::ZERO, size)).or_else(|| self.canvases.iter().find_map(|c| c.frame).map(|frame| frame.page))
    }
    /// That, or else the region of the page it's drawn on.
    fn set_region(&self) -> Option<Aabb> {
        self.own_region().or_else(|| match &self.paper {
            Some(Ground::Page(under)) => under.set_region(),
            _ => None,
        })
    }
    /// The region of a page that isn't typeset: its size, or that of the
    /// page it's drawn on.
    fn sized_region(&self) -> Option<Aabb> {
        if self.size.is_none() && self.canvases.iter().any(|c| c.frame.is_some()) { None } else { self.set_region() }
    }
    /// Fails if a page set to `region` isn't as big as `under`, the page
    /// it's to be drawn on.
    fn check_fits(caller: &str, region: Option<Aabb>, under: &Page) -> RhaiResult<()> {
        let (Some(region), Some(paper)) = (region, under.set_region()) else { return Ok(()) };
        if (region.mins - paper.mins).length() < 0.01 && (region.maxs - paper.maxs).length() < 0.01 {
            return Ok(());
        }
        let size = |r: Aabb| format!("{} x {}", r.extents().x, r.extents().y);
        Err(format!("{}: the page is {} and the page it's drawn on is {}; they must be the same size", caller, size(region), size(paper)).into())
    }
    /// `canvas` as it's rendered: padded by its margin, or a tile's frame.
    /// `None` if there's nothing to render.
    pub fn render_canvas(&self, canvas: &CanvasData) -> Option<JournalCanvas> {
        let mut rendered: JournalCanvas = canvas.into();
        // Strokes the visual editor hid aren't drawn.
        if canvas.has_hidden() {
            rendered.keep_strokes(&canvas.strokes.iter().map(|s| !s.hidden).collect::<Vec<_>>());
        }
        if rendered.frame().is_none() {
            if !rendered.has_strokes() {
                return None;
            }
            match self.sized_region() {
                Some(region) => rendered.set_frame(Some(Frame::whole(region))),
                None => rendered.pad(self.margin_for(canvas)),
            }
        }
        if let Some(crop) = self.crop {
            if !rendered.has_strokes() {
                return None;
            }
            rendered.set_frame(Some(Frame::whole(crop)));
        }
        Some(rendered)
    }
    /// Its set size (`page.size`), or the size of the page it's drawn on,
    /// if it has one.
    pub fn fixed_size(&self) -> Option<[f32; 2]> {
        self.sized_region().map(|r| [r.extents().x, r.extents().y])
    }
    fn get_size(&mut self) -> Dynamic {
        self.fixed_size().map_or(Dynamic::UNIT, |[x, y]| Dynamic::from(Vec2::new(x as f64, y as f64)))
    }
    /// `page.size = vec2(width, height)`: the page is the region from
    /// the origin to there, whatever is drawn on it, and strokes past its
    /// edges are cut off; `()` for as big as its strokes (the default).
    fn set_size(&mut self, size: Dynamic) -> RhaiResult<()> {
        if size.is_unit() {
            self.size = None;
            return Ok(());
        }
        let type_name = size.type_name();
        let size: PVec = size.try_cast::<Vec2>()
            .ok_or_else(|| -> Box<EvalAltResult> { format!("page.size: expected a vec (width, height) or (), got {}", type_name).into() })?
            .into();
        if !(size.x >= 1.0 && size.y >= 1.0) {
            return Err(format!("page.size: width and height must be at least 1, got ({}, {})", size.x, size.y).into());
        }
        if let Some(Ground::Page(under)) = &self.paper {
            Self::check_fits("page.size", Some(Aabb::new(PVec::ZERO, size)), under)?;
        }
        self.size = Some(size);
        Ok(())
    }
    /// The margin rendered around `canvas`: the page's `margin`, or by
    /// default half the largest brush size on the canvas, the least that
    /// keeps brush marks at the edges from being cut off. (The bounds
    /// already include the strokes' widths.)
    pub fn margin_for(&self, canvas: &CanvasData) -> f32 {
        match self.margin {
            Some(margin) => margin as f32,
            None => canvas.strokes.iter().map(|s| s.style.brush_size() / 2.0).fold(0.0, f32::max),
        }
    }
    fn get_margin(&mut self) -> Dynamic {
        self.margin.map_or(Dynamic::UNIT, Dynamic::from)
    }
    /// `page.margin = 20.0` (canvas units, 0 for none), or `()` for the
    /// default.
    fn set_margin(&mut self, margin: Dynamic) -> Result<(), Box<EvalAltResult>> {
        if margin.is_unit() {
            self.margin = None;
            return Ok(());
        }
        let value = margin.as_float().or_else(|_| margin.as_int().map(|i| i as f64))
            .map_err(|t| -> Box<EvalAltResult> { format!("page.margin: expected a number or (), got {}", t).into() })?;
        if !(value >= 0.0) || !value.is_finite() {
            return Err(format!("page.margin: must be a finite number of at least 0, got {}", value).into());
        }
        self.margin = Some(value);
        Ok(())
    }
    fn get_paper(&mut self) -> Dynamic {
        match &self.paper {
            None => Dynamic::UNIT,
            Some(Ground::Paper(paper)) => Dynamic::from(paper.name().to_string()),
            Some(Ground::Page(under)) => Dynamic::from(Page::clone(under)),
        }
    }
    /// `page.paper = "cream"`, or another page to draw it on, as that page
    /// is now, or `()` for the journal's.
    fn set_paper(&mut self, paper: Dynamic) -> Result<(), Box<EvalAltResult>> {
        if paper.is_unit() {
            self.paper = None;
            return Ok(());
        }
        let paper = match paper.try_cast_result::<Page>() {
            Ok(under) => return self.set_ground(under),
            Err(paper) => paper,
        };
        let wanted = || format!("one of {}, a page, or ()", Paper::NAMES.join(", "));
        let name = paper.clone().into_string()
            .map_err(|t| -> Box<EvalAltResult> { format!("page.paper: expected {}, got {}", wanted(), t).into() })?;
        self.paper = Some(Ground::Paper(Paper::parse(&name).ok_or_else(|| -> Box<EvalAltResult> { format!("page.paper: expected {}, got '{}'", wanted(), name).into() })?));
        Ok(())
    }
    fn set_ground(&mut self, under: Page) -> Result<(), Box<EvalAltResult>> {
        const CALLER: &str = "page.paper";
        if under.canvases.iter().any(|c| c.frame.is_some_and(|f| f.is_tile())) {
            return Err(format!("{}: that page is a tile; draw on the page it came from, and split this one", CALLER).into());
        }
        if under.set_region().is_none() {
            return Err(format!("{}: a page to draw on needs a size: set its page.size", CALLER).into());
        }
        Self::check_fits(CALLER, self.own_region(), &under)?;
        self.paper = Some(Ground::Page(Rc::new(under)));
        Ok(())
    }
    fn get_background(&mut self) -> Dynamic {
        self.background.as_ref().map_or(Dynamic::UNIT, |(name, _)| name.clone().into())
    }
    /// `page.background = "black"`, or `()` for nothing.
    fn set_background(&mut self, background: Dynamic) -> Result<(), Box<EvalAltResult>> {
        if background.is_unit() {
            self.background = None;
            return Ok(());
        }
        let name = background.into_immutable_string()
            .map_err(|t| -> Box<EvalAltResult> { format!("page.background: expected a colour string or (), got {}", t).into() })?;
        let colour = parse_color(&name).map_err(|e| -> Box<EvalAltResult> { format!("page.background: {}", e).into() })?;
        self.background = Some((name, colour.map(|v| (v * 255.0).round() as u8)));
        Ok(())
    }
    /// The page's name in output files, given its index in the entry.
    pub fn label(&self, index: usize) -> String {
        self.name.clone().unwrap_or_else(|| format!("page_{}", index))
    }
    fn get_name(&mut self) -> Dynamic {
        self.name.clone().map_or(Dynamic::UNIT, Dynamic::from)
    }
    fn set_name(&mut self, name: Dynamic) -> Result<(), Box<EvalAltResult>> {
        self.name = Some(check_name("page.name", name)?);
        Ok(())
    }
    fn get_svg_style(&mut self) -> Dynamic {
        match &self.svg_style {
            None => Dynamic::UNIT,
            Some(style) => {
                let mut map = rhai::Map::new();
                for (key, value) in SVG_STYLE_KEYS.iter().zip([style.roughness, style.point_sample_distance, style.trail_off_percent, style.noise_amplitude]) {
                    // Via the shortest decimal form, so 0.3 reads back as 0.3
                    // rather than 0.30000001192092896.
                    let value: f64 = value.to_string().parse().expect("a float's string form parses");
                    map.insert((*key).into(), Dynamic::from(value));
                }
                Dynamic::from_map(map)
            }
        }
    }
    /// `()` for simple strokes, or a map of options; any left out keep their
    /// defaults.
    fn set_svg_style(&mut self, style: Dynamic) -> Result<(), Box<EvalAltResult>> {
        const CALLER: &str = "page.svg_style";
        if style.is_unit() {
            self.svg_style = None;
            return Ok(());
        }
        let type_name = style.type_name();
        let options = style.try_cast::<rhai::Map>()
            .ok_or_else(|| -> Box<EvalAltResult> { format!("{}: expected a map of options or (), got {}", CALLER, type_name).into() })?;
        check_keys(CALLER, &options, &SVG_STYLE_KEYS)?;
        let get = |key: &str, default: f32| -> Result<f32, Box<EvalAltResult>> {
            match number(CALLER, &options, key)? {
                Some(n) if n >= 0.0 => Ok(n),
                Some(n) => Err(format!("{}: '{}' can't be negative, got {}", CALLER, key, n).into()),
                None => Ok(default),
            }
        };
        let d = SvgStyle::DEFAULT;
        let point_sample_distance = get("point_sample_distance", d.point_sample_distance)?;
        if point_sample_distance == 0.0 {
            return Err(format!("{}: 'point_sample_distance' must be positive", CALLER).into());
        }
        self.svg_style = Some(SvgStyle {
            roughness: get("roughness", d.roughness)?,
            point_sample_distance,
            trail_off_percent: get("trail_off_percent", d.trail_off_percent)?,
            noise_amplitude: get("noise_amplitude", d.noise_amplitude)?,
        });
        Ok(())
    }
    /// `page.split(#{ columns, rows })`, or `#{ tile_width, tile_height }`
    /// for tiles of a given size (in canvas units; the grid grows evenly
    /// round the page to a whole number of them), or a mix: one option
    /// across and one down, each 1 tile by default.
    ///
    /// The page is everything its renders cover, every canvas with its
    /// margin, and the tiles divide it evenly. Each tile page has a part of
    /// each canvas, named as the canvas was, rendering exactly its share of
    /// the pixels the whole canvas's render would have: placed side by side
    /// in order, a canvas's tiles make that render (over the whole page, so
    /// canvases' tiles line up with each other too). Strokes crossing a
    /// seam are drawn whole in each tile they reach and cut off at its
    /// edges, with the same brush texture, so they carry on unbroken.
    ///
    /// Tiles are named `{name}_{row}_{column}`, counting from 0, so the page
    /// needs a name. Their `tile` property gives their place in the grid.
    fn split_with(&mut self, options: Map) -> Result<rhai::Array, Box<EvalAltResult>> {
        const CALLER: &str = "page.split";
        check_keys(CALLER, &options, &["columns", "rows", "tile_width", "tile_height"])?;
        let name = self.name.clone()
            .ok_or_else(|| format!("{}: name the page first; its tiles are named after it ({{name}}_{{row}}_{{column}})", CALLER))?;
        // Typeset pages are framed to the whole page: they split by it.
        let whole = |frame: &Frame| frame.columns == 1 && frame.rows == 1;
        if self.canvases.iter().any(|canvas| canvas.frame.is_some_and(|f| !whole(&f))) {
            return Err(format!("{}: the page is already a tile; split the page it came from instead", CALLER).into());
        }
        let canvases: Vec<(usize, &CanvasData)> = self.canvases.iter().enumerate()
            .filter(|(_, canvas)| !canvas.strokes.is_empty() || canvas.frame.is_some()).collect();
        // A page of a set size splits by it; others by what their canvases
        // render.
        let mut region = match self.sized_region() {
            Some(region) => region,
            None => {
                let mut region = Aabb::new_invalid();
                for (_, canvas) in &canvases {
                    let bounds = match canvas.frame {
                        Some(frame) => frame.page,
                        None => self.render_canvas(canvas).expect("the canvas has strokes").bounds(),
                    };
                    region.take_point(bounds.mins);
                    region.take_point(bounds.maxs);
                }
                region
            }
        };
        if canvases.is_empty() {
            return Err(format!("{}: the page has nothing drawn on it to split", CALLER).into());
        }
        // How many tiles across and down, growing the region to a whole
        // number of tiles where they have a set size.
        let mut grid = |count_key: &str, size_key: &str, axis: usize| -> Result<u32, Box<EvalAltResult>> {
            let extent = region.extents()[axis].max(1.0);
            match (options.get(count_key), number(CALLER, &options, size_key)?) {
                (Some(_), Some(_)) => Err(format!("{}: give '{}' or '{}', not both", CALLER, count_key, size_key).into()),
                (Some(count), None) => match count.as_int() {
                    Ok(n) if (1..=1000).contains(&n) => Ok(n as u32),
                    _ => Err(format!("{}: '{}' should be a whole number from 1 to 1000, got {}", CALLER, count_key, count).into()),
                },
                (None, Some(size)) if size > 0.0 && size.is_finite() => {
                    let count = (extent / size).ceil().clamp(1.0, 1000.0);
                    let grow = (count * size - extent) / 2.0;
                    region.mins[axis] -= grow;
                    region.maxs[axis] = region.mins[axis] + count * size;
                    Ok(count as u32)
                }
                (None, Some(size)) => Err(format!("{}: '{}' must be positive, got {}", CALLER, size_key, size).into()),
                (None, None) => Ok(1),
            }
        };
        let columns = grid("columns", "tile_width", 0)?;
        let rows = grid("rows", "tile_height", 1)?;
        Ok(self.tiles(&name, region, columns, rows).into_iter().map(Dynamic::from).collect())
    }
    /// The page, named `name`, cut into tiles that divide `region` evenly,
    /// row by row, each drawn on its part of the page this is drawn on.
    fn tiles(&self, name: &str, region: Aabb, columns: u32, rows: u32) -> Vec<Page> {
        // Every stroke keeps its texture's seed from the whole canvas.
        let seeded: Vec<(usize, CanvasData)> = self.canvases.iter().enumerate()
            .filter(|(_, canvas)| !canvas.strokes.is_empty() || canvas.frame.is_some())
            .map(|(i, canvas)| {
                let seeds = JournalCanvas::from(canvas).stroke_seeds();
                let mut canvas = canvas.clone();
                for (stroke, seed) in canvas.strokes.iter_mut().zip(seeds) {
                    stroke.seed = Some(seed);
                }
                (i, canvas)
            }).collect();
        let papers: Vec<Option<Ground>> = match &self.paper {
            Some(Ground::Page(under)) => under.tiles(&under.label_under(name), region, columns, rows).into_iter()
                .map(|tile| Some(Ground::Page(Rc::new(tile)))).collect(),
            paper => vec![paper.clone(); (columns * rows) as usize],
        };
        let places = (0..rows).flat_map(|row| (0..columns).map(move |column| (row, column)));
        places.zip(papers).map(|((row, column), paper)| {
            let canvases = seeded.iter().map(|(i, canvas)| {
                let mut part = canvas.clone();
                part.frame = Some(Frame {
                    page: region,
                    column, columns, row, rows,
                    svg_seed: stable_hash(&format!("{}_{}", name, canvas.label(*i))),
                });
                // Named as it was, since its index might change.
                part.name = Some(canvas.label(*i));
                part
            }).collect();
            Page {
                canvases,
                name: Some(format!("{}_{}_{}", name, row, column)),
                svg_style: self.svg_style.clone(),
                margin: self.margin,
                // Each tile is framed to its part of the page.
                size: None,
                crop: None,
                // What happened lies where it is on the whole page.
                effects: self.effects.clone(),
                paper,
                background: self.background.clone(),
            }
        }).collect()
    }
    /// A tile's place in its page's grid, or `()`.
    fn get_tile(&mut self) -> Dynamic {
        let Some(frame) = self.canvases.iter().find_map(|c| c.frame) else { return Dynamic::UNIT };
        let mut map = Map::new();
        for (key, value) in [("row", frame.row), ("column", frame.column), ("rows", frame.rows), ("columns", frame.columns)] {
            map.insert(key.into(), Dynamic::from(value as i64));
        }
        Dynamic::from_map(map)
    }
    fn build_extra(builder: &mut TypeBuilder<Self>) {
        builder
            .with_fn("add", Self::add_canvas)
            .with_fn("add", Self::add_effect)
            .with_fn("new_page", Self::default)
            .with_fn("new_page", |ctx: NativeCallContext, options: Map| apply_props(&ctx, "new_page", Page::default(), options, &PAGE_PROPS))
            .with_get_set("name", Self::get_name, Self::set_name)
            .with_get_set("svg_style", Self::get_svg_style, Self::set_svg_style)
            .with_get_set("margin", Self::get_margin, Self::set_margin)
            .with_get_set("size", Self::get_size, Self::set_size)
            .with_get_set("paper", Self::get_paper, Self::set_paper)
            .with_get_set("background", Self::get_background, Self::set_background)
            .with_fn("split", |page: &mut Page| page.split_with(Map::new()))
            .with_fn("split", Self::split_with)
            .with_get("tile", Self::get_tile)
        ;
    }
}

pub(super) fn register(engine: &mut Engine) {
    engine
        .build_type::<Entry>()
        .build_type::<Page>();
}
