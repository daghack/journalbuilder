//! Renders journals as SVG (rasterised on the CPU by resvg, as
//! `journalbuild --svg` does) and compares each canvas's image with the one
//! committed in tests/svg_renders/<journal>/<entry>/. These need no GPU, so they
//! check what journals draw where Darkly can't run (a cloud sandbox, CI).
//!
//! Images are compared with a tolerance, so float and rasteriser differences
//! between machines pass while moved, missing or restyled strokes don't. On
//! a failure the new render and a diff (changed pixels in red) are written
//! to target/svg-render-diffs/<journal>/<entry>/ to look at.
//!
//! When a change means to alter what's drawn, look at the diffs, then
//! update the committed images and commit them with the change:
//!
//! ```bash
//! UPDATE_SVG_RENDERS=1 cargo test --release --test svg_renders
//! ```

mod common;

use common::compare;
use scribe::journal::publish::page_svg_renders;
use scribe::journal::rhaientries::{Journal, Resources};
use std::collections::BTreeSet;
use std::path::{Path, PathBuf};

const ROOT: &str = env!("CARGO_MANIFEST_DIR");

/// Passed to `page_svg_renders` like `journalbuild --scale`: a tenth of full
/// size keeps the committed images small but strokes still visible.
const SCALE: f32 = 0.1;

/// Which pages of each entry to render: all, or only some (big journals
/// would make slow tests and large images).
enum Pages {
    All,
    Only(&'static [usize]),
}

/// Every entry of `journal`, in `journals_dir`.
fn check(journals_dir: &str, journal: &str, pages: Pages) {
    let journal = Journal::open(format!("{}/{}/{}", ROOT, journals_dir, journal)).unwrap_or_else(|e| panic!("{}", e));
    let only = match pages {
        Pages::All => None,
        Pages::Only(pages) => Some(pages),
    };
    let failures: Vec<String> = journal.manifest.entries.iter().filter_map(|name| check_entry(&journal, name, only).err()).collect();
    assert!(failures.is_empty(), "{}", failures.join("\n\n"));
    // Committed images of entries no longer there.
    let dir = PathBuf::from(format!("{}/tests/svg_renders/{}", ROOT, journal.name()));
    let gone: Vec<String> = std::fs::read_dir(&dir).map(|entries| entries.flatten()
        .filter_map(|entry| entry.file_name().into_string().ok())
        .filter(|name| !journal.manifest.entries.contains(name))
        .collect()).unwrap_or_default();
    if std::env::var_os("UPDATE_SVG_RENDERS").is_some() {
        for name in &gone {
            std::fs::remove_dir_all(dir.join(name)).unwrap();
        }
    } else {
        assert!(gone.is_empty(), "tests/svg_renders/{} has images of entries {} no longer has: {}", journal.name(), journal.name(), gone.join(", "));
    }
}

/// Entry `name`'s images, or what's wrong with them.
fn check_entry(journal: &Journal, name: &str, only: Option<&[usize]>) -> Result<(), String> {
    let mut engine = journal.engine(Resources::library())?;
    let entry = journal.build_entry(&mut engine, name)?;
    let shown = format!("{}/{}", journal.name(), name);

    let expected_dir = PathBuf::from(format!("{}/tests/svg_renders/{}", ROOT, shown));
    let diff_dir = PathBuf::from(format!("{}/target/svg-render-diffs/{}", ROOT, shown));
    let _ = std::fs::remove_dir_all(&diff_dir);
    let update = std::env::var_os("UPDATE_SVG_RENDERS").is_some();
    if update {
        std::fs::create_dir_all(&expected_dir).unwrap();
    }

    let mut rendered = BTreeSet::new();
    let mut failures = Vec::new();
    for page in entry.finished(only) {
        for (name, _svg, png) in page_svg_renders(&page, SCALE) {
            let file = format!("{}.png", name);
            let expected_path = expected_dir.join(&file);
            rendered.insert(file.clone());
            if update {
                std::fs::write(&expected_path, &png).unwrap();
                continue;
            }
            let actual = image::load_from_memory(&png).expect("the render is a PNG").to_rgba8();
            let problem = match std::fs::read(&expected_path) {
                Err(_) => Some("no committed image".to_string()),
                Ok(bytes) => compare(&image::load_from_memory(&bytes).expect("a PNG").to_rgba8(), &actual, &diff_dir, &name),
            };
            if let Some(problem) = problem {
                std::fs::create_dir_all(&diff_dir).unwrap();
                std::fs::write(diff_dir.join(&file), &png).unwrap();
                failures.push(format!("{}: {}", file, problem));
            }
        }
    }

    // Committed images of canvases no longer drawn.
    for file in committed(&expected_dir).difference(&rendered) {
        if update {
            std::fs::remove_file(expected_dir.join(file)).unwrap();
        } else {
            failures.push(format!("{}: committed, but the canvas is no longer drawn", file));
        }
    }
    if rendered.is_empty() {
        return Err(format!("{} drew no canvases", shown));
    }
    if !failures.is_empty() {
        return Err(format!(
            "{}'s SVG renders differ from tests/svg_renders/{}:\n  {}\nNew renders and diffs are in {}. If the change is meant, \
             update them with UPDATE_SVG_RENDERS=1 cargo test --release --test svg_renders",
            shown, shown, failures.join("\n  "), diff_dir.display()
        ));
    }
    Ok(())
}

fn committed(dir: &Path) -> BTreeSet<String> {
    std::fs::read_dir(dir).map(|entries| {
        entries.filter_map(|entry| entry.ok()?.file_name().into_string().ok())
            .filter(|name| name.ends_with(".png"))
            .collect()
    }).unwrap_or_default()
}

#[test]
fn smoke_fixture() {
    check("tests/smoke_journals", "smoke", Pages::All);
}

#[test]
fn showcase() {
    check("webapp/journals", "showcase", Pages::All);
}

/// Page 0 of every entry of the repository's journals, in journals/, as
/// scripts/smoke.sh renders them.
macro_rules! first_pages {
    ($($journal:ident),* $(,)?) => {
        const CHECKED_JOURNALS: &[&str] = &[$(stringify!($journal)),*];
        $(
            #[test]
            fn $journal() {
                check("journals", stringify!($journal), Pages::Only(&[0]));
            }
        )*
    };
}

first_pages!(
    becoming_us,
    black_priests,
    copper_letter_1,
    first_codex,
    journal_entries,
    lang_font,
    loche_rules,
    matter_of_pyrius,
    nivelia_letters,
    raven_constellations,
    welcome_home,
);

/// The journals Claude made, every page of each: their entries are books
/// of many pages.
#[test]
fn claude_generated() {
    check("journals", "claude_generated", Pages::All);
}

/// Journals still being worked on, whose pages change too often to keep
/// images of. Their entries are still evaluated by tests/journal_scripts.rs.
const NOT_COMPARED: &[&str] = &["event_22", "ansyil_journal", "whisperlight"];

#[test]
fn every_journal_is_checked() {
    let checked = [CHECKED_JOURNALS, &["showcase", "claude_generated"], NOT_COMPARED].concat();
    let missing: Vec<String> = ["journals", "webapp/journals"].iter()
        .flat_map(|dir| std::fs::read_dir(format!("{}/{}", ROOT, dir)).unwrap())
        .filter_map(|entry| {
            let entry = entry.ok()?;
            entry.path().join("journal.json").is_file().then(|| entry.file_name().into_string().ok())?
        })
        .filter(|name| !checked.contains(&name.as_str()))
        .collect();
    assert!(missing.is_empty(), "add these journals to first_pages! in tests/svg_renders.rs: {}", missing.join(", "));
}
