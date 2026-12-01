use super::*;
use crate::journal::rhaientries::{Edits, Resources};
use std::rc::Rc;

const STORY: &str = "Lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do eiusmod tempor incididunt ut labore et dolore magna aliqua. Ut enim ad minim veniam, quis nostrud exercitation ullamco laboris nisi ut aliquip ex ea commodo consequat. Duis aute irure dolor in reprehenderit in voluptate velit esse cillum dolore eu fugiat nulla pariatur.";

/// A glyphset of two glyphs, the second with two variants.
const MARKS: &str = r#"{ "glyphs": { "a": "M -0.5 0.5 L 0 -0.5 L 0.5 0.5", "b": ["M -0.5 0 L 0.5 0", "M 0 -0.5 L 0 0.5"] } }"#;

fn files(files: &[(&str, &str)]) -> Vec<(String, String)> {
    files.iter().map(|(n, s)| (n.to_string(), s.to_string())).collect()
}

/// An engine with the library, a story and some marked-up content, and
/// the glyphset `marks` as `marks`.
fn engine_with(marks: &str) -> JournalEngine {
    let mut resources = Resources::library();
    resources.text = resources.text.with_overlay(files(&[("story", STORY)]));
    resources.markdown = resources.markdown.with_overlay(files(&[("marked", "Lorem *ipsum* dolor sit amet")]));
    resources.glyphsets = resources.glyphsets.with_overlay(files(&[("marks", marks)]));
    let book = resources.glyphset_book().expect("the glyphsets load");
    JournalEngine::with_resources(Rc::new(book), resources)
}

/// A page 600 by 800, a line across it at y = 400 (no width to speak of).
const SCRIPT: &str = r#"
    let pen = new_style(new_brush_style("black", "Ink Pen", 0.5), new_handwriting_style());
    let page = new_page(#{ size: vec2(600, 800) });
    page.add(new_canvas().add(new_line(vec2(0, 400), vec2(600, 400)), pen));
    journal_entry.add(page);
"#;

/// The edits file with `objects` on page_0, in one layer.
fn layer(objects: &str) -> String {
    format!(r#"{{ "version": 1, "pages": {{ "page_0": {{ "layers": [{{ "id": "base", "objects": [{}] }}] }} }} }}"#, objects)
}

fn run(engine: &mut JournalEngine, edits: &str) -> Entry {
    engine.set_edits(Edits::parse(edits).unwrap_or_else(|e| panic!("{}\n{}", e, edits)));
    engine.build_entry_str(SCRIPT).expect("the script runs")
}

fn run_layer(objects: &str) -> (Entry, LayerReport) {
    let mut engine = engine_with(MARKS);
    let entry = run(&mut engine, &layer(objects));
    (entry, engine.layer_report().clone())
}

/// Every point of the strokes of the canvas named `name` on page 0.
fn points_of(entry: &Entry, name: &str) -> Vec<PVec> {
    entry.pages[0].canvases.iter().find(|c| c.name.as_deref() == Some(name))
        .map(|c| c.strokes.iter().flat_map(|s| s.path.points_within()).collect())
        .unwrap_or_default()
}

fn layer_points(entry: &Entry) -> Vec<PVec> {
    points_of(entry, "layer-base")
}

fn bounds_of(points: &[PVec]) -> Aabb {
    let mut b = Aabb::new_invalid();
    for p in points {
        b.take_point(*p);
    }
    b
}

fn no_problems(report: &LayerReport) {
    for object in &report.objects {
        assert!(object.problem.is_none(), "{}: {:?}", object.id, object.problem);
    }
}

#[test]
fn layers_parse_and_are_checked() {
    let edits = Edits::parse(&layer(r#"{ "kind": "text", "id": "t", "frame": { "box": [0, 0, 100, 50] }, "text": { "body": "hi" } }"#)).unwrap();
    let Object::Text(t) = &edits.pages["page_0"].layers[0].objects[0] else { panic!("a text") };
    assert_eq!((t.text.style.as_str(), t.text.flow, t.turn), (DEFAULT_STYLE, true, 0.0), "what's left out takes its default");
    for (objects, want) in [
        (r#"{ "kind": "text", "id": "t", "frame": { "box": [0, 0, 100, 50] }, "text": { "body": "hi" }, "spin": 3 }"#, "unknown field `spin`"),
        (r#"{ "kind": "blob", "id": "t" }"#, "unknown variant `blob`"),
        (r#"{ "kind": "text", "id": "t", "frame": { "box": [0, 0, 0, 50] }, "text": { "body": "hi" } }"#, "width and height above 0"),
        (r#"{ "kind": "text", "id": "t", "frame": { "box": [0, 0, 9, 9] }, "text": { "body": "hi", "content": "story" } }"#, "takes one"),
        (r#"{ "kind": "text", "id": "t", "frame": { "box": [0, 0, 9, 9] }, "text": {} }"#, "needs a body or a content item"),
        (r#"{ "kind": "text", "id": "t", "frame": { "box": [0, 0, 9, 9] }, "text": { "body": "hi", "mode": "fit" } }"#, "'mode' is for text on a path"),
        (r#"{ "kind": "text", "id": "t", "frame": { "box": [0, 0, 9, 9] }, "text": { "body": "hi", "align": "middle" } }"#, "unknown align 'middle'"),
        (r#"{ "kind": "text", "id": "t", "frame": { "box": [0, 0, 9, 9] }, "text": { "body": "hi", "layout": "zigzag" } }"#, "unknown layout 'zigzag'"),
        (r#"{ "kind": "text", "id": "t", "frame": { "box": [0, 0, 9, 9] }, "text": { "body": "hi", "color": "nope" } }"#, "colour"),
        (r#"{ "kind": "path", "id": "p", "d": "M 0 0 L 10 10", "text": { "body": "hi", "align": "left" } }"#, "a path's text takes a 'mode'"),
        (r#"{ "kind": "path", "id": "p", "d": "M 0 0 X 10" }"#, "doesn't parse"),
        (r#"{ "kind": "path", "id": "p", "d": "M 0 0", "pen": { "brush_size": 0 } }"#, "brush size"),
        (r#"{ "kind": "glyph", "id": "g", "glyphset": "marks", "glyph": "a", "at": [0, 0], "scale": [0, 1] }"#, "can't be 0"),
        (r#"{ "kind": "glyph", "id": "g", "glyphset": "marks", "glyph": "a", "at": [0, 0], "skew": 90 }"#, "under 89"),
        (r#"{ "kind": "path", "id": "a b", "d": "M 0 0" }"#, "letters, digits"),
        (r#"{ "kind": "path", "id": "base", "d": "M 0 0" }"#, "used twice"),
    ] {
        let err = Edits::parse(&layer(objects)).unwrap_err();
        assert!(err.contains(want), "{}\n  wanted: {}\n  got: {}", objects, want, err);
    }
    assert!(Edits::parse(r#"{ "version": 1, "pages": { "a b": { "layers": [] } } }"#).is_err(), "labels are page names");
}

#[test]
fn layers_write_what_they_read() {
    let text = layer(&[
        r#"{ "kind": "text", "id": "t", "frame": { "region": { "at": [300, 200], "margin": 12 } }, "turn": 5, "text": { "content": "story", "flow": false, "size": 18, "align": "justify", "layout": "flat" } }"#,
        r#"{ "kind": "path", "id": "p", "d": "M 0 0 L 100 0", "pen": { "style": "old_hand", "color": "red" }, "drawn": false, "text": { "body": "x", "mode": "repeat" } }"#,
        r#"{ "kind": "glyph", "id": "g", "glyphset": "marks", "glyph": "b", "variant": 1, "at": [5, 5], "size": 30, "scale": [-1, 1], "reshape": { "d": "M 0 0 L 1 1", "from": "00" } }"#,
        r#"{ "kind": "illustration", "id": "i", "name": "styled_text", "inputs": { "text": "hi" }, "example": true, "at": [1, 2], "turn": 10 }"#,
    ].join(", "));
    let edits = Edits::parse(&text).unwrap();
    let written = serde_json::to_string(&edits.pages).unwrap();
    let again: BTreeMap<String, PageLayers> = serde_json::from_str(&written).unwrap();
    assert_eq!(again, edits.pages);
    assert!(!written.contains("\"hidden\"") && !written.contains("\"locked\""), "defaults aren't written: {}", written);
}

#[test]
fn every_kind_draws_over_the_page() {
    let (entry, report) = run_layer(&[
        r#"{ "kind": "text", "id": "boxed", "frame": { "box": [20, 20, 260, 160] }, "text": { "body": "Lorem ipsum dolor sit amet" } }"#,
        r#"{ "kind": "text", "id": "free", "frame": { "region": { "at": [300, 600] } }, "text": { "body": "Lorem ipsum dolor" } }"#,
        r#"{ "kind": "path", "id": "along", "d": "M 300 50 C 400 0 500 100 580 50", "text": { "body": "lorem ipsum" } }"#,
        r#"{ "kind": "path", "id": "fitted", "d": "M 300 150 L 580 150", "drawn": false, "text": { "body": "lorem", "mode": "fit" } }"#,
        r#"{ "kind": "path", "id": "repeated", "d": "M 300 250 L 580 250", "text": { "body": "ab", "mode": "repeat" } }"#,
        r#"{ "kind": "glyph", "id": "glyph", "glyphset": "marks", "glyph": "a", "at": [100, 300], "size": 50 }"#,
        r#"{ "kind": "illustration", "id": "drawing", "name": "styled_text", "example": true, "options": { "width": 200 }, "at": [150, 700] }"#,
    ].join(", "));
    no_problems(&report);
    assert_eq!(report.objects.iter().map(|o| o.id.as_str()).collect::<Vec<_>>(), ["boxed", "free", "along", "fitted", "repeated", "glyph", "drawing"]);
    assert_eq!(entry.pages[0].canvases.len(), 2, "the script's canvas, then the layer's");
    for object in &report.objects {
        let [x, y, w, h] = object.ink.unwrap_or_else(|| panic!("{} drew nothing", object.id));
        assert!(w > 0.0 && h > 0.0, "{}: {:?}", object.id, [x, y, w, h]);
        assert_eq!((object.page.as_str(), object.layer.as_str()), ("page_0", "base"));
    }
    // The box's text stays in the box.
    let boxed = report.object("boxed").unwrap();
    let [x, y, w, h] = boxed.ink.unwrap();
    assert!(x >= 17.0 && y >= 17.0 && x + w <= 283.0 && y + h <= 183.0, "{:?}", boxed.ink);
    assert_eq!(boxed.overflow, Some(0));
    // The repeated text runs to the path's end, the fitted text spans it.
    for id in ["fitted", "repeated"] {
        let [x, _, w, _] = report.object(id).unwrap().ink.unwrap();
        assert!(x < 320.0 && x + w > 540.0, "{}: {:?}", id, report.object(id).unwrap().ink);
    }
    // The illustration's centre is where it was put.
    let drawing = report.object("drawing").unwrap();
    let [x, y, w, h] = drawing.ink.unwrap();
    assert!((x + w / 2.0 - 150.0).abs() < 2.0 && (y + h / 2.0 - 700.0).abs() < 2.0, "{:?}", drawing.ink);
}

#[test]
fn frames_reflow_when_resized_and_tilt_with_their_text() {
    let body = r#""text": { "body": "Lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do eiusmod tempor" }"#;
    let narrow = run_layer(&format!(r#"{{ "kind": "text", "id": "t", "frame": {{ "box": [20, 20, 120, 300] }}, {} }}"#, body)).0;
    let wide = run_layer(&format!(r#"{{ "kind": "text", "id": "t", "frame": {{ "box": [20, 20, 500, 300] }}, {} }}"#, body)).0;
    let (n, w) = (bounds_of(&layer_points(&narrow)), bounds_of(&layer_points(&wide)));
    assert!(n.extents().y > w.extents().y * 1.5, "a narrower box takes more lines: {:?} {:?}", n, w);

    let (plain, _) = run_layer(&format!(r#"{{ "kind": "text", "id": "t", "frame": {{ "box": [100, 100, 300, 200] }}, {} }}"#, body));
    let (turned, report) = run_layer(&format!(r#"{{ "kind": "text", "id": "t", "frame": {{ "box": [100, 100, 300, 200] }}, "turn": 30, {} }}"#, body));
    let affine = placing([0.0, 0.0], 30.0, [1.0, 1.0], 0.0, PVec::new(250.0, 200.0));
    let (a, b) = (layer_points(&plain), layer_points(&turned));
    assert_eq!(a.len(), b.len(), "the same text, set the same way");
    assert!(a.iter().zip(&b).all(|(p, q)| (affine.apply(*p) - *q).length() < 1e-2), "turned with its frame");
    let [tl, ..] = report.objects[0].corners.unwrap();
    let expected = affine.apply(PVec::new(100.0, 100.0));
    assert!((tl[0] - expected.x).abs() < 1e-3 && (tl[1] - expected.y).abs() < 1e-3, "{:?}", report.objects[0].corners);
}

#[test]
fn regions_are_the_free_space_at_their_point() {
    let region = |at: [f32; 2], margin: f32| {
        let (entry, report) = run_layer(&format!(r#"{{ "kind": "text", "id": "r", "frame": {{ "region": {{ "at": [{}, {}], "margin": {} }} }}, "text": {{ "body": "Lorem ipsum" }} }}"#, at[0], at[1], margin));
        (entry, report.objects[0].clone())
    };
    // Above the script's line, and below it: each its own region.
    let (_, above) = region([300.0, 200.0], 10.0);
    let [x, y, w, h] = above.local.unwrap();
    assert!(y >= 9.0 && y + h <= 391.0 && x >= 9.0 && x + w <= 591.0, "kept clear of the line and in from the edges: {:?}", above.local);
    let (_, below) = region([300.0, 600.0], 10.0);
    assert!(below.local.unwrap()[1] >= 400.0);
    // A bigger margin, a smaller region.
    let (_, tighter) = region([300.0, 200.0], 40.0);
    assert!(tighter.local.unwrap()[3] < above.local.unwrap()[3] - 50.0, "{:?} {:?}", tighter.local, above.local);
    // On the line itself, nothing's free.
    let (entry, lost) = region([300.0, 400.0], 10.0);
    assert!(lost.problem.unwrap().contains("isn't in free space"));
    assert!(layer_points(&entry).is_empty());
}

#[test]
fn regions_avoid_what_is_beneath_them_hidden_or_not() {
    let objects = |hidden: &str| [
        format!(r#"{{ "kind": "path", "id": "bar", "d": "M 0 200 L 600 200", {} "pen": {{ "brush_size": 0.5 }} }}"#, hidden),
        r#"{ "kind": "text", "id": "r", "frame": { "region": { "at": [300, 100] } }, "text": { "body": "Lorem ipsum" } }"#.to_string(),
    ].join(", ");
    let (_, report) = run_layer(&objects(""));
    let [_, y, _, h] = report.object("r").unwrap().local.unwrap();
    assert!(y + h <= 195.0, "above the bar: {:?}", report.object("r").unwrap().local);
    let (_, hidden) = run_layer(&objects(r#""hidden": true,"#));
    assert_eq!(hidden.object("r").unwrap().local, report.object("r").unwrap().local, "hiding reflows nothing");
}

#[test]
fn threads_flow_in_drawing_order() {
    let frame = |id: &str, y: f32, flow: bool| format!(r#"{{ "kind": "text", "id": "{}", "frame": {{ "box": [20, {}, 200, 40] }}, "text": {{ "content": "story", "flow": {}, "size": 16 }} }}"#, id, y, flow);
    let (_, report) = run_layer(&[frame("one", 20.0, true), frame("two", 100.0, true), frame("three", 200.0, true), frame("again", 300.0, false)].join(", "));
    no_problems(&report);
    let places: Vec<usize> = report.objects.iter().map(|o| o.thread.as_ref().unwrap().index).collect();
    assert_eq!(places, [0, 1, 2, 0]);
    let left: Vec<usize> = report.objects.iter().map(|o| o.overflow.unwrap()).collect();
    assert!(left[0] > left[1] && left[1] > left[2] && left[2] > 0, "each takes up where the last stopped: {:?}", left);
    // Its own seed sets its glyphs a little differently.
    assert!(left[3].abs_diff(left[0]) < 15, "flow: false starts over: {:?}", left);
    // Across layers, bottom first.
    let edits = format!(r#"{{ "version": 1, "pages": {{ "page_0": {{ "layers": [
        {{ "id": "low", "objects": [{}] }}, {{ "id": "high", "objects": [{}] }}] }} }} }}"#, frame("first", 20.0, true), frame("second", 100.0, true));
    let mut engine = engine_with(MARKS);
    run(&mut engine, &edits);
    assert_eq!(engine.layer_report().object("second").unwrap().thread.as_ref().unwrap().index, 1);
}

#[test]
fn marked_up_content_is_set_marked_up() {
    let (_, report) = run_layer(r#"{ "kind": "text", "id": "t", "frame": { "box": [20, 20, 400, 100] }, "text": { "content": "marked" } }"#);
    no_problems(&report);
    let (_, report) = run_layer(r#"{ "kind": "text", "id": "t", "frame": { "box": [20, 20, 400, 100] }, "text": { "content": "nothing_here" } }"#);
    assert!(report.objects[0].problem.as_ref().unwrap().contains("no content item"));
}

#[test]
fn frames_follow_their_paths() {
    let ring = r#"{ "kind": "path", "id": "ring", "d": "M 100 300 L 400 300 L 400 600 L 100 600 Z", "drawn": false }"#;
    let (_, report) = run_layer(&format!(r#"{}, {{ "kind": "text", "id": "t", "frame": {{ "path": "ring" }}, "text": {{ "body": "{}" }} }}"#, ring, STORY));
    no_problems(&report);
    let [x, y, w, h] = report.object("t").unwrap().ink.unwrap();
    assert!(x >= 97.0 && y >= 297.0 && x + w <= 403.0 && y + h <= 603.0, "{:?}", report.object("t").unwrap().ink);
    let (_, report) = run_layer(r#"{ "kind": "text", "id": "t", "frame": { "path": "gone" }, "text": { "body": "hi" } }"#);
    assert!(report.objects[0].problem.as_ref().unwrap().contains("isn't on this page"));
    let (_, report) = run_layer(r#"{ "kind": "path", "id": "line", "d": "M 0 0 L 9 9" }, { "kind": "text", "id": "t", "frame": { "path": "line" }, "text": { "body": "hi" } }"#);
    assert!(report.object("t").unwrap().problem.as_ref().unwrap().contains("encloses nothing"));
}

#[test]
fn glyphs_follow_their_glyphset_and_drop_stale_reshaping() {
    let glyph = |reshape: &str| format!(r#"{{ "kind": "glyph", "id": "g", "glyphset": "marks", "glyph": "b", "variant": 1, "at": [100, 100], "size": 40, "turn": 90 {} }}"#, reshape);
    let mut engine = engine_with(MARKS);
    let entry = run(&mut engine, &layer(&glyph("")));
    let hash = engine.layer_report().objects[0].glyph_hash.clone().unwrap();
    // Variant 1, the stroke down, turned a quarter: across, 40 wide.
    let b = bounds_of(&layer_points(&entry));
    assert!((b.extents().x - 20.0).abs() < 1.5 && b.extents().y < 3.0, "{:?}", b);
    assert_eq!(hash, source_hash(&glyph_source(engine.glyphsets(), "marks", "b", 1).unwrap()));

    // Reshaped while the glyph is as it was: its own shape.
    let reshaped = glyph(&format!(r#", "reshape": {{ "d": "M 0 0 L 0.5 0", "from": "{}" }}"#, hash));
    let entry = run(&mut engine, &layer(&reshaped));
    assert!(!engine.layer_report().objects[0].reshape_dropped);
    let b = bounds_of(&layer_points(&entry));
    assert!(b.extents().y > 8.0 && b.extents().x < 3.0, "turned from across to down: {:?}", b);

    // The glyph changed: the reshaping goes, with a note.
    let changed = MARKS.replace("M 0 -0.5 L 0 0.5", "M 0 -0.8 L 0 0.8");
    let mut engine = engine_with(&changed);
    let entry = run(&mut engine, &layer(&reshaped));
    let report = &engine.layer_report().objects[0];
    assert!(report.reshape_dropped && report.problem.as_ref().unwrap().contains("dropped"));
    assert_ne!(report.glyph_hash.as_ref(), Some(&hash));
    assert!((bounds_of(&layer_points(&entry)).extents().x - 32.0).abs() < 1.5, "the glyph as it is now");
    assert!(engine.warnings().iter().any(|w| w.contains("reshaping was dropped")));

    let (_, report) = run_layer(r#"{ "kind": "glyph", "id": "g", "glyphset": "marks", "glyph": "z", "at": [0, 0] }"#);
    assert!(report.objects[0].problem.as_ref().unwrap().contains("has no glyph 'z'"));
}

#[test]
fn illustrations_take_their_inputs_by_name() {
    let drawn = |style: &str| {
        let (entry, report) = run_layer(&format!(r#"{{ "kind": "illustration", "id": "i", "name": "styled_text", "at": [300, 600],
            "inputs": {{ "text": "Lorem ipsum dolor", "style": {{ "$source": {{ "type": "style", "name": "{}" }} }} }} }}"#, style));
        no_problems(&report);
        layer_points(&entry)
    };
    assert_ne!(drawn("plain_hand"), drawn("old_hand"), "each in the style it names");
    let (_, report) = run_layer(r#"{ "kind": "illustration", "id": "i", "name": "styled_text" }"#);
    assert!(report.objects[0].problem.as_ref().unwrap().contains("no value for its input"), "{:?}", report.objects[0].problem);
    let (_, report) = run_layer(r#"{ "kind": "illustration", "id": "i", "name": "styled_text", "example": true, "canvas": 3 }"#);
    assert!(report.objects[0].problem.as_ref().unwrap().contains("no canvas 3"));
}

#[test]
fn an_objects_ink_is_its_own() {
    let text = r#"{ "kind": "text", "id": "mine", "frame": { "box": [300, 500, 250, 200] }, "text": { "body": "Lorem ipsum dolor sit amet" } }"#;
    let alone = run_layer(text).0;
    let after = run_layer(&format!(r#"{{ "kind": "path", "id": "other", "d": "M 10 10 L 200 30" }}, {{ "kind": "glyph", "id": "g", "glyphset": "marks", "glyph": "a", "at": [50, 600] }}, {}"#, text)).0;
    let mine = |entry: &Entry| {
        let canvas = entry.pages[0].canvases.iter().find(|c| c.name.as_deref() == Some("layer-base")).unwrap();
        canvas.strokes.iter().rev().take_while(|s| s.path.points_within().iter().all(|p| p.x >= 290.0)).flat_map(|s| s.path.points_within()).collect::<Vec<_>>()
    };
    assert!(!mine(&alone).is_empty());
    assert_eq!(mine(&alone), mine(&after));
}

#[test]
fn the_scripts_strokes_are_as_they_were() {
    let mut engine = engine_with(MARKS);
    let plain = run(&mut engine, r#"{ "version": 1 }"#);
    let layered = run_layer(r#"{ "kind": "text", "id": "t", "frame": { "box": [20, 20, 200, 100] }, "text": { "body": "Lorem" } }"#).0;
    let script = |entry: &Entry| entry.pages[0].canvases[0].strokes.iter().flat_map(|s| s.path.points_within()).collect::<Vec<_>>();
    assert_eq!(script(&plain), script(&layered));
    assert_eq!(plain.pages[0].canvases.len(), 1);
}

#[test]
fn hidden_layers_and_objects_are_there_but_not_drawn() {
    let edits = r#"{ "version": 1, "pages": { "page_0": { "layers": [
        { "id": "shown", "objects": [{ "kind": "path", "id": "a", "d": "M 0 0 L 50 50" }, { "kind": "path", "id": "b", "d": "M 0 50 L 50 0", "hidden": true }] },
        { "id": "gone", "hidden": true, "objects": [{ "kind": "path", "id": "c", "d": "M 0 0 L 50 0" }] }] } } }"#;
    let mut engine = engine_with(MARKS);
    let entry = run(&mut engine, edits);
    let page = &entry.pages[0];
    let names: Vec<String> = page.rendered_canvases().map(|(name, _)| name).collect();
    assert_eq!(names, ["0", "layer-shown"], "a layer with nothing shown isn't rendered");
    let shown = page.canvases.iter().find(|c| c.name.as_deref() == Some("layer-shown")).unwrap();
    assert_eq!(shown.strokes.iter().map(|s| s.hidden).collect::<Vec<_>>(), [false, true]);
}

#[test]
fn layers_for_pages_that_are_not_there_are_warned_of() {
    let mut engine = engine_with(MARKS);
    run(&mut engine, r#"{ "version": 1, "pages": { "cover": { "layers": [{ "id": "l", "objects": [] }] } } }"#);
    assert_eq!(engine.layer_report().lost_pages, ["cover"]);
    assert!(engine.warnings().iter().any(|w| w.contains("no page 'cover'")));
}

#[test]
fn a_region_is_picked_as_a_frame_finds_it() {
    let mut engine = engine_with(MARKS);
    let entry = run(&mut engine, r#"{ "version": 1 }"#);
    let region = region_at(&entry.pages[0], PVec::new(300.0, 600.0), 20.0, 0.0).unwrap().expect("a region below the line");
    assert!(encloses(&region, PVec::new(300.0, 600.0)) && !encloses(&region, PVec::new(300.0, 200.0)));
    assert!(region_at(&entry.pages[0], PVec::new(300.0, 401.0), 20.0, 0.0).unwrap().is_none());
}
