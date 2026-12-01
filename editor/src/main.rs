//! journaledit: a desktop editor for journal pages, with no code in it.
//! It shows an entry's pages as journalbuild draws them, and what it
//! places on them is kept in the journal's own files.

mod app;
mod content;
mod darkly_worker;
mod frames;
mod geometry;
mod glyph_edit;
mod glyph_file;
mod glyph_objects;
mod glyph_path;
mod glyph_view;
mod glyphs;
mod illustrations;
mod model;
mod objects;
mod option_tree;
mod page_view;
mod pen;
mod script;
mod select;
mod shape;
mod style_form;
mod styles;
mod watch;
mod worker;

use std::path::PathBuf;

use gpui_kit::component::{v_flex, ActiveTheme};
use gpui_kit::prelude::*;
use gpui_kit::*;
use scribe::journal::rhaientries::{Journal, DEFAULT_JOURNALS_DIRS, DEFAULT_LIBRARY_DIR};

const USAGE: &str = "Usage: journaledit [<journal>] [--entry E] [--page P]
                  [--journals-dir DIR] [--library DIR] [--zoom PERCENT]
                  [--darkly] [--darkly-scale S] [--parchment]
                  [--snapshot PATH] [--snapshot-after S]

  <journal>           A journal's name in the journals directory, or the path
                      of a journal's directory (anything with a /). Without
                      one, journaledit lists the journals to pick from.
  --entry E           The entry to open (default: its first).
  --page P            The page to open, by name or number (default: 0).
  --journals-dir DIR  Directory containing journals (default: the
                      project's journals/, then the web editor's built-in
                      ones).
  --library DIR       The built-in library (default: webapp/library/).
  --zoom PERCENT      Open zoomed to this, about the page's middle (default:
                      the page fitted to the window).
  --darkly            Open showing the page as Darkly renders it, again a
                      moment after each change (⇧⌘R switches views; ⌘R
                      renders it at once).
  --darkly-scale S    Darkly's pixels per page unit: 0.25, 0.5 or 1
                      (default: 0.5).
  --parchment         Darkly renders on parchment.
  --snapshot PATH     Save an image of the window to PATH once the page is
                      drawn, and quit (builds with the snapshot feature).
  --snapshot-after S  Not before S seconds from opening, for changes made
                      meanwhile to show.";

struct Args {
    journal: Option<String>,
    entry: Option<String>,
    page: Option<String>,
    journals_dirs: Vec<String>,
    library_dir: String,
    zoom: Option<f32>,
    snapshot: Option<PathBuf>,
    snapshot_after: f32,
    darkly: bool,
    darkly_scale: f32,
    parchment: bool,
}

fn parse_args() -> Result<Args, String> {
    let mut args = Args {
        journal: None,
        entry: None,
        page: None,
        journals_dirs: DEFAULT_JOURNALS_DIRS.iter().map(|dir| dir.to_string()).collect(),
        library_dir: DEFAULT_LIBRARY_DIR.to_string(),
        zoom: None,
        snapshot: None,
        snapshot_after: 0.0,
        darkly: false,
        darkly_scale: 0.5,
        parchment: false,
    };
    let mut given = std::env::args().skip(1);
    while let Some(arg) = given.next() {
        match arg.as_str() {
            "--entry" => args.entry = Some(given.next().ok_or("--entry needs an entry's name")?),
            "--page" => args.page = Some(given.next().ok_or("--page needs a page's name or number")?),
            "--journals-dir" => args.journals_dirs = vec![given.next().ok_or("--journals-dir needs a directory")?],
            "--library" => args.library_dir = given.next().ok_or("--library needs a directory")?,
            "--zoom" => {
                let zoom = given.next().ok_or("--zoom needs a percentage")?;
                args.zoom = Some(zoom.trim_end_matches('%').parse::<f32>().ok().filter(|z| *z > 0.0).ok_or(format!("--zoom {}: not a percentage above 0", zoom))? / 100.0);
            }
            "--snapshot-after" => {
                let after = given.next().ok_or("--snapshot-after needs a number of seconds")?;
                args.snapshot_after = after.parse::<f32>().ok().filter(|s| *s >= 0.0).ok_or(format!("--snapshot-after {}: not a number of seconds", after))?;
            }
            "--darkly" => args.darkly = true,
            "--parchment" => args.parchment = true,
            "--darkly-scale" => {
                let scale = given.next().ok_or("--darkly-scale needs 0.25, 0.5 or 1")?;
                args.darkly_scale = match scale.as_str() {
                    "0.25" | ".25" => 0.25,
                    "0.5" | ".5" => 0.5,
                    "1" | "1.0" => 1.0,
                    _ => return Err(format!("--darkly-scale {}: Darkly renders at 0.25, 0.5 or 1", scale)),
                };
            }
            "--snapshot" => {
                if !cfg!(feature = "snapshot") {
                    return Err("--snapshot needs a build with the snapshot feature (cargo build -p journaledit --features snapshot)".into());
                }
                args.snapshot = Some(PathBuf::from(given.next().ok_or("--snapshot needs a file to save to")?));
            }
            "-h" | "--help" => {
                println!("{}", USAGE);
                std::process::exit(0);
            }
            flag if flag.starts_with('-') => return Err(format!("unknown option {}", flag)),
            name if args.journal.is_none() => args.journal = Some(name.to_string()),
            extra => return Err(format!("one journal at a time; {} too", extra)),
        }
    }
    Ok(args)
}

fn main() {
    let args = match parse_args() {
        Ok(args) => args,
        Err(err) => {
            eprintln!("journaledit: {}\n\n{}", err, USAGE);
            std::process::exit(2);
        }
    };
    let opened = match &args.journal {
        Some(name) => match Journal::find(name, &args.journals_dirs) {
            Ok(journal) => {
                if let Some(entry) = &args.entry {
                    if !journal.manifest.entries.contains(entry) {
                        eprintln!("journaledit: {} has no entry '{}'; entries: {}", journal.name(), entry, journal.manifest.entries.join(", "));
                        std::process::exit(2);
                    }
                }
                Some(app::Opened { journal, library_dir: PathBuf::from(&args.library_dir), entry: args.entry.clone(), page: args.page.clone(), zoom: args.zoom, snapshot: args.snapshot.clone().map(|path| (path, std::time::Duration::from_secs_f32(args.snapshot_after))), darkly: args.darkly.then_some((args.darkly_scale, args.parchment)) })
            }
            Err(err) => {
                eprintln!("journaledit: {}", err);
                std::process::exit(2);
            }
        },
        None => None,
    };
    gpui_kit::application().with_assets(app::Icons).run(move |cx| {
        gpui_kit::init(cx);
        app::init(cx);
        match opened {
            Some(opened) => app::open(opened, cx),
            None => open_picker(args.journals_dirs, PathBuf::from(&args.library_dir), cx),
        }
    });
}

/// A window listing the journals to open one of.
fn open_picker(journals_dirs: Vec<String>, library_dir: PathBuf, cx: &mut App) {
    let options = WindowOptions {
        window_bounds: Some(WindowBounds::Windowed(Bounds::centered(None, size(px(420.), px(560.)), cx))),
        titlebar: Some(TitlebarOptions { title: Some("journaledit".into()), ..Default::default() }),
        ..Default::default()
    };
    let _ = gpui_kit::open_window(options, cx, |_, cx| cx.new(|_| Picker { names: Journal::names_in(&journals_dirs), journals_dirs, library_dir }));
    cx.activate(true);
}

struct Picker {
    names: Vec<String>,
    journals_dirs: Vec<String>,
    library_dir: PathBuf,
}

impl Render for Picker {
    fn render(&mut self, _: &mut Window, cx: &mut Context<Self>) -> impl IntoElement {
        let theme = cx.theme();
        let hover = theme.list_hover;
        v_flex()
            .size_full()
            .bg(theme.background)
            .text_color(theme.foreground)
            .p_4()
            .gap_2()
            .child(div().text_lg().font_weight(FontWeight::SEMIBOLD).child("Open a journal"))
            .child(
                v_flex().id("journals").flex_1().overflow_y_scroll().gap_0p5().children(self.names.iter().enumerate().map(|(i, name)| {
                    let name = name.clone();
                    div()
                        .id(("journal", i))
                        .px_2()
                        .py_1()
                        .rounded_md()
                        .cursor_pointer()
                        .hover(move |s| s.bg(hover))
                        .child(name.clone())
                        .on_click(cx.listener(move |this, _, window, cx| {
                            match Journal::find(&name, &this.journals_dirs) {
                                Ok(journal) => {
                                    app::open(app::Opened { journal, library_dir: this.library_dir.clone(), entry: None, page: None, zoom: None, snapshot: None, darkly: None }, cx);
                                    window.remove_window();
                                }
                                Err(err) => eprintln!("journaledit: {}", err),
                            }
                        }))
                })),
            )
    }
}
