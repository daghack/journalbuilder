//! `journalbuild` as it's run: an entry that fails doesn't stop the others
//! rendering, and the run says which failed and why, and exits non-zero.
//! Entries' scripts run side by side, but it reads as if they'd gone in
//! order.

use std::path::Path;
use std::process::Command;

const BIN: &str = env!("CARGO_BIN_EXE_journalbuild");

const DRAWS: &str = r#"
let canvas = new_canvas();
canvas.add(new_circle(vec2(0.0, 0.0), 60.0), new_style(new_brush_style("black", "Ink Pen", #{ brush_size: 1.0 }), new_handwriting_style()));
journal_entry.add(new_page().add(canvas));
"#;

fn write_journal(dir: &Path, entries: &[(&str, &str)]) {
    std::fs::create_dir_all(dir.join("entries")).unwrap();
    let names: Vec<String> = entries.iter().map(|(name, _)| format!("{:?}", name)).collect();
    std::fs::write(dir.join("journal.json"), format!(r#"{{ "version": 1, "title": "T", "entries": [{}] }}"#, names.join(", "))).unwrap();
    for (name, source) in entries {
        std::fs::write(dir.join("entries").join(format!("{}.rhai", name)), source).unwrap();
    }
}

#[test]
fn an_entry_that_fails_doesnt_stop_the_others() {
    // It renders with Darkly, so without a GPU there's nothing to check.
    if !Command::new(BIN).arg("--check-gpu").output().unwrap().status.success() {
        eprintln!("skipping: no GPU for Darkly");
        return;
    }
    let dir = std::env::temp_dir().join(format!("scribe-journalbuild-{}", std::process::id()));
    let _ = std::fs::remove_dir_all(&dir);
    let journal = dir.join("partly_broken");
    let out = dir.join("out");
    write_journal(&journal, &[
        ("first", DRAWS),
        ("throws", "throw \"deliberately failing\";"),
        ("syntax", "let oops = ;"),
        ("last", DRAWS),
    ]);

    let run = Command::new(BIN).arg(&journal).args(["--scale", "0.1", "--supersample", "1", "--output-dir"]).arg(&out).output().unwrap();
    let stderr = String::from_utf8_lossy(&run.stderr);

    assert!(!run.status.success(), "should fail: {}", stderr);
    for (name, rendered) in [("first", true), ("throws", false), ("syntax", false), ("last", true)] {
        assert_eq!(out.join(name).join("darkly_page_0_0.png").is_file(), rendered, "{}'s render: {}", name, stderr);
    }
    let summary = stderr.split("2 of 4 entries failed").nth(1).unwrap_or_else(|| panic!("no summary: {}", stderr));
    assert!(summary.contains("throws") && summary.contains("deliberately failing"), "{}", summary);
    assert!(summary.contains("syntax") && summary.contains("Syntax error"), "{}", summary);
    assert!(stderr.contains("Rendered 2 pages") && stderr.contains("(first, last)"), "{}", stderr);

    let _ = std::fs::remove_dir_all(&dir);
}

/// Darkly grows a layer past its canvas for a stroke that reaches past it,
/// past what a GPU takes unless it's asked for more.
#[test]
fn strokes_reach_past_the_tallest_page() {
    if !Command::new(BIN).arg("--check-gpu").output().unwrap().status.success() {
        eprintln!("skipping: no GPU for Darkly");
        return;
    }
    let dir = std::env::temp_dir().join(format!("scribe-journalbuild-tall-{}", std::process::id()));
    let _ = std::fs::remove_dir_all(&dir);
    let journal = dir.join("tall");
    write_journal(&journal, &[("tall", r#"
        let canvas = new_canvas();
        canvas.add(new_polyline([vec2(20.0, -300.0), vec2(20.0, 8400.0)]), new_style(new_brush_style("black", "Ink Pen", #{ brush_size: 4.0 }), new_handwriting_style()));
        journal_entry.add(new_page(#{ size: vec2(40.0, 8150.0) }).add(canvas));
    "#)]);
    let out = dir.join("out");
    for renderer in [&[][..], &["--renderer", "exact"], &["--renderer", "darkly"]] {
        let run = Command::new(BIN).arg(&journal).args(renderer).args(["--supersample", "1", "--output-dir"]).arg(&out).output().unwrap();
        assert!(run.status.success(), "{:?}: {}", renderer, String::from_utf8_lossy(&run.stderr));
        let image = image::open(out.join("tall/darkly_page_0_0.png")).unwrap().to_rgba8();
        assert_eq!(image.dimensions(), (40, 8150));
        for y in [0, 4000, 8149] {
            assert!((0..40).any(|x| image.get_pixel(x, y)[3] > 200), "{:?}: ink at {}", renderer, y);
        }
    }
    let _ = std::fs::remove_dir_all(&dir);
}

/// Pages come out the same whether the GPU filters them down or the CPU
/// does, however finely they were drawn.
#[test]
fn the_gpu_filters_pages_as_the_cpu_does() {
    if !Command::new(BIN).arg("--check-gpu").output().unwrap().status.success() {
        eprintln!("skipping: no GPU for Darkly");
        return;
    }
    let dir = std::env::temp_dir().join(format!("scribe-journalbuild-filter-{}", std::process::id()));
    let _ = std::fs::remove_dir_all(&dir);
    let journal = dir.join("filter");
    write_journal(&journal, &[("filter", r##"
        let canvas = new_canvas();
        for i in 0..12 {
            let style = new_style(new_brush_style(if i % 2 == 0 { "#9b2318" } else { "#23407a80" }, "Ink Pen", #{ brush_size: 1.0 + i }), new_handwriting_style());
            canvas.add(new_polyline([vec2(3.0, 5.0 + 11.0 * i), vec2(140.0, 130.0 - 9.0 * i), vec2(211.0, 7.0 * i)]), style);
        }
        journal_entry.add(new_page(#{ size: vec2(213.0, 137.0) }).add(canvas));
    "##)]);
    // (Seven times is more than the GPU's filter shares its sums for.)
    for finer in ["1.5", "3", "7"] {
        let [gpu, cpu] = [false, true].map(|cpu| {
            let out = dir.join(if cpu { "cpu" } else { "gpu" });
            let mut run = Command::new(BIN);
            if cpu {
                run.env("JOURNAL_CPU_PIXELS", "1");
            }
            let run = run.arg(&journal).args(["--renderer", "darkly", "--supersample", finer, "--output-dir"]).arg(&out).output().unwrap();
            assert!(run.status.success(), "{}: {}", finer, String::from_utf8_lossy(&run.stderr));
            image::open(out.join("filter/darkly_page_0_0.png")).unwrap().to_rgba8()
        });
        assert_eq!((gpu.dimensions(), cpu.dimensions()), ((213, 137), (213, 137)));
        assert!(gpu.pixels().filter(|p| p[3] > 0).count() > 5000, "it's drawn on");
        let most = gpu.as_raw().iter().zip(cpu.as_raw()).map(|(a, b)| a.abs_diff(*b)).max().unwrap();
        assert!(most <= 1, "{} times as fine: off by {}", finer, most);
    }
    let _ = std::fs::remove_dir_all(&dir);
}

#[test]
fn entries_run_side_by_side_but_speak_in_order() {
    let dir = std::env::temp_dir().join(format!("scribe-journalbuild-order-{}", std::process::id()));
    let _ = std::fs::remove_dir_all(&dir);
    let journal = dir.join("ordered");
    // The first takes the longest, so the others are done before it.
    let says = |name: &str, turns: u32| format!(r#"
        print("{name} starts");
        let sum = 0;
        for i in 0..{turns} {{ sum += i % 7; }}
        warn("{name} warns");
        debug("{name} ends");
        {DRAWS}"#);
    let names: Vec<String> = (0..24).map(|i| format!("entry_{}", i)).collect();
    let mut entries: Vec<(&str, String)> = names.iter().enumerate().map(|(i, name)| (name.as_str(), says(name, if i == 0 { 2_000_000 } else { 10 }))).collect();
    entries[3].1 = "print(\"entry_3 starts\"); warn(\"entry_3 warns\"); throw \"deliberately failing\";".to_string();
    entries[5].1 = "print(\"entry_5 starts\");".to_string();
    let entries: Vec<(&str, &str)> = entries.iter().map(|(name, source)| (*name, source.as_str())).collect();
    write_journal(&journal, &entries);

    let out = dir.join("out");
    let run = Command::new(BIN).arg(&journal).args(["--svg", "--scale", "0.1", "--output-dir"]).arg(&out).output().unwrap();
    let (stdout, stderr) = (String::from_utf8_lossy(&run.stdout), String::from_utf8_lossy(&run.stderr));
    assert!(!run.status.success(), "should fail: {}", stderr);

    let mut printed = Vec::new();
    let mut warned = Vec::new();
    for (i, name) in names.iter().enumerate() {
        printed.push(format!("{} starts", name));
        match i {
            3 => warned.extend(["warning: entry_3 warns (line 1)".to_string(), "error: entry_3: deliberately failing".to_string()]),
            5 => warned.push("error: entry_5 produced no pages".to_string()),
            _ => {
                warned.push(format!("warning: {} warns (line 5)", name));
                printed.push(format!("6:9 | \"{} ends\"", name));
            }
        }
        assert_eq!(out.join(name).join("page_0_0.svg").is_file(), i != 3 && i != 5, "{}'s render: {}", name, stderr);
    }
    assert_eq!(stdout.lines().collect::<Vec<_>>(), printed);
    let said: Vec<&str> = stderr.lines().take(warned.len()).collect();
    for (said, expected) in said.iter().zip(&warned) {
        // Errors name the script's file.
        let (kind, rest) = expected.split_once(": ").unwrap();
        let matches = if kind == "warning" { said == expected } else {
            let name = &rest[..7];
            said.starts_with("error: ") && said.contains(&format!("entries/{}.rhai", name)) && said.contains(rest[7..].trim_start_matches(": "))
        };
        assert!(matches, "expected {:?}, got {:?}", expected, said);
    }
    assert!(stderr.contains("2 of 24 entries failed") && stderr.contains("Rendered 22 pages"), "{}", stderr);

    let _ = std::fs::remove_dir_all(&dir);
}

#[test]
fn a_stitch_joins_an_entrys_pages_or_every_entrys() {
    if !Command::new(BIN).arg("--check-gpu").output().unwrap().status.success() {
        eprintln!("skipping: no GPU for Darkly");
        return;
    }
    let dir = std::env::temp_dir().join(format!("scribe-journalbuild-stitch-{}", std::process::id()));
    let _ = std::fs::remove_dir_all(&dir);
    let journal = dir.join("stitched");
    // Pages 100 by 100 at the scale they're rendered at.
    let page = |name: &str| format!(r#"{{
        let canvas = new_canvas();
        canvas.add(new_circle(vec2(100.0, 100.0), 60.0), new_style(new_brush_style("black", "Ink Pen", #{{ brush_size: 2.0 }}), new_handwriting_style()));
        journal_entry.add(new_page(#{{ name: "{}", size: vec2(200.0, 200.0) }}).add(canvas));
    }}"#, name);
    write_journal(&journal, &[("one", &page("a")), ("two", &(page("b_1") + &page("b_2") + &page("b_3")))]);
    let build = |out: &str, args: &[&str]| {
        let out = dir.join(out);
        let run = Command::new(BIN).arg(&journal).args(["--scale", "0.5", "--supersample", "1", "--output-dir"]).arg(&out).args(args).output().unwrap();
        assert!(run.status.success(), "{:?}: {}", args, String::from_utf8_lossy(&run.stderr));
        out
    };
    let size = |path: std::path::PathBuf| image::image_dimensions(&path).unwrap_or_else(|e| panic!("{}: {}", path.display(), e));

    let entry = build("entry", &["--stitch", "entry"]);
    assert_eq!(size(entry.join("two/darkly_b_1-3.png")), (300, 100));
    assert!(!entry.join("stitched.png").exists());

    let row = build("journal", &["--stitch", "journal"]);
    assert_eq!(size(row.join("stitched.png")), (400, 100));
    assert!(row.join("one/darkly_a.png").is_file(), "the pages are written too");

    let rows = build("rows", &["--stitch", "rows"]);
    assert_eq!(size(rows.join("stitched.png")), (300, 200));

    let pdf = build("pdf", &["--stitch", "rows", "--pdf"]);
    assert!(pdf.join("stitched.pdf").is_file());
    assert!(!pdf.join("one").exists(), "one PDF of every entry, none of each");

    let _ = std::fs::remove_dir_all(&dir);
}
