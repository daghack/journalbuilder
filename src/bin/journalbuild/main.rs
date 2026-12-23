use scribe::journal::rhaientries::{Journal, LockLibrary, Resources, DEFAULT_JOURNALS_DIRS, DEFAULT_LIBRARY_DIR};
use scribe::journal::{fonts, darkly, publish};
use scribe::journal::pdf::PdfWriter;
use scribe::journal::progress::{clock, Progress};
use std::cell::RefCell;

use std::rc::Rc;

/// Create the output directory, or clear out the renders (`.png`, `.svg`
/// and `.pdf` files) of earlier runs, so renamed or removed pages don't
/// linger. Other files are left alone.
fn prepare_output_dir(dir: &str) -> Result<(), String> {
    let io_error = |what: &str, e: std::io::Error| format!("couldn't {} {}: {}", what, dir, e);
    std::fs::create_dir_all(dir).map_err(|e| io_error("create", e))?;
    let mut cleared = 0;
    for entry in std::fs::read_dir(dir).map_err(|e| io_error("read", e))? {
        let path = entry.map_err(|e| io_error("read", e))?.path();
        let is_render = path.extension().is_some_and(|ext| ext == "png" || ext == "svg" || ext == "pdf");
        if path.is_file() && is_render {
            std::fs::remove_file(&path).map_err(|e| format!("couldn't remove the earlier render {}: {}", path.display(), e))?;
            cleared += 1;
        }
    }
    if cleared > 0 {
        println!("Cleared {} earlier render(s) from {}", cleared, dir);
    }
    Ok(())
}

/// Report characters drawn with the fallback glyph; with `strict`, stop
/// before rendering instead.
fn check_missing_glyphs(symd: &fonts::FontBook, strict: bool) -> Result<(), String> {
    if let Some(report) = symd.missing_glyph_report() {
        if strict {
            return Err(format!("{} (failing because of --strict-glyphs)", report));
        }
        eprintln!("warning: {}", report);
    }
    Ok(())
}

const DEFAULT_SUPERSAMPLE: f32 = 3.0;

const USAGE: &str = "Usage: journalbuild <journal> [--entry E[,E...]] [--page N[,N...]]
                    [--svg] [--scale S] [--supersample K] [--strict-glyphs]
                    [--parchment] [--pdf] [--stitch N|entry|journal|rows]
                    [--crop X,Y,W,H] [--sheet COLS] [--run FILE.rhai]
                    [--answers] [--journals-dir DIR] [--library DIR]
                    [--output-dir DIR]
       journalbuild --check-locks [<journal>] [--journals-dir DIR] [--library DIR]
       journalbuild --check-gpu

  <journal>           A journal's name in the journals directory, or the path
                      of a journal's directory (anything with a /): its
                      journal.json, its entries in entries/, and its own
                      resources (locks/, layouts/, illustrations/, chains/,
                      styles/, lib/, glyphsets/, content/, images/) over the
                      library's, and the visual editor's edits to its
                      canvases (edits/ENTRY.json), which are applied. An
                      entry that fails doesn't stop the others
                      rendering: the failures are listed at the end, and the
                      exit status is 1.
  --entry E,...       Build only these entries, by name (default: every
                      entry, in the manifest's order).
  --page P,...        Render only these pages of each entry built, by index
                      (0-based) or by name. Other pages' existing output is
                      kept.
  --svg               Render each canvas as an SVG ({page}_{canvas}.svg) and
                      that SVG as a PNG, on the CPU, instead of with Darkly:
                      it needs no GPU, and so takes no --parchment, --pdf,
                      --stitch or --supersample. Stroke widths are geometric
                      widths there, while in Darkly they scale brush
                      pressure.
  --parchment         Render each page as one image on parchment,
                      darkly_{page}.png, its canvases layered in order: a
                      mottled scroll browning toward its edges. Pages get
                      a border of parchment round their strokes; each tile
                      of a split page is a sheet of its own. Light inks are
                      drawn dark, so they show, and ink soaks in a little
                      unevenly: very slightly thinner in places.
  --pdf               Put each entry's pages in one PDF, {entry}.pdf, a page
                      per page, rather than writing images: each page's
                      canvases layered into one image (on parchment,
                      with --parchment), 150 canvas units to the inch.
                      With --stitch, a PDF page per stitch.
  --stitch N          Also lay every N pages side by side, in order, tops
                      level, named for the pages they hold: page_0 to
                      page_5 as darkly_page_0-5.png (the last may have
                      fewer; a page left alone isn't stitched). Pages are rendered as one image
                      each, darkly_{page}.png, as with --parchment (which
                      it goes with, on parchment, or without, on nothing).
                      With --pdf, the PDF's pages are the stitches instead
                      (a page left alone at the end is a page of its own).
  --stitch entry      The same, with all of an entry's pages in one stitch,
                      however many it has.
  --stitch journal    Lay the pages of every entry built side by side in one
                      image, in the entries' order (or --entry's), named for
                      the journal and beside the entries' directories:
                      {journal}.png. Pages are rendered as one image each too,
                      as with --stitch N. With --pdf, {journal}.pdf, one page,
                      is written instead of a PDF per entry.
  --stitch rows       The same, with each entry's pages on a row of their own,
                      the rows one under another.
  --crop X,Y,W,H      Render only that region of each page, in canvas units
                      (x and y its top-left corner): to look closely at
                      part of a page, quickly.
  --sheet COLS        Render the pages as one contact sheet instead,
                      sheet.png in each entry's directory, COLS pages
                      across, in order (with --svg, from the SVG renders).
  --run FILE.rhai     Run a script with the journal's resources instead of
                      its entries, as an entry is run, and render the pages
                      it adds, if any, into FILE's name in the output
                      directory: for trying things out.
  --answers           Also write each entry's answer key, answers.md, beside
                      its renders: every chain it ran, what each was given
                      and shows, and each deduction lock's solution, hints
                      and effort.
  --strict-glyphs     Fail an entry before rendering it if any of its characters
                      had no glyph (by default they're drawn as X and listed
                      as a warning).
  --scale S           Scale output images (default 1.0), brushes included.
                      Darkly work scales with output size, so e.g. 0.25
                      renders much faster.
  --supersample K     Render Darkly output at K times the size and filter it
                      back down (default 3; any number >= 1, and 1 turns it
                      off). Smooths thin, aliased strokes, at the cost of
                      memory, which grows with K squared. Stops short of K
                      where a render would pass 8192 pixels across or down.
  --journals-dir DIR  Directory containing journals (default: the
                      repository's journals/, then webapp/journals/, the
                      web editor's built-in ones).
  --library DIR       The built-in library journals' resources stand in
                      front of (default: the repository's webapp/library/).
  --output-dir DIR    Where to write renders, a directory per entry (default:
                      NAME_output in the current directory, its entries'
                      directories emptied first unless --page). In a given
                      directory, earlier .png/.svg/.pdf renders in an
                      entry's directory are cleared first (except with
                      --page); other files are kept.
  --check-locks       Run every lock file's examples, and every chain
                      file's, through lock and unlock, instead of building
                      a journal: the library's, or a journal's own, and
                      then the journal's checks (checks/NAME.rhai: scripts
                      that test its puzzles, passing if they run without
                      an error, so assert() what should hold).
  --check-gpu         Check that Darkly can render (there's a GPU wgpu can
                      use), instead of building a journal; fails if not.
                      Without one, --svg renders still work, and cargo
                      test checks them (tests/svg_renders.rs).";

struct Args {
    strict_glyphs: bool,
    answers: bool,
    check_locks: bool,
    check_gpu: bool,
    journal: Option<String>,
    journals_dirs: Vec<String>,
    library_dir: String,
    entries: Option<Vec<String>>,
    pages: Option<Vec<String>>,
    svg: bool,
    scale: f32,
    supersample: f32,
    output_dir: Option<String>,
    parchment: bool,
    pdf: bool,
    stitch: Option<publish::Stitch>,
    crop: Option<[f32; 4]>,
    sheet: Option<usize>,
    run: Option<String>,
}

/// A comma-separated list, `what` naming it in errors.
fn list(value: &str) -> Result<Vec<String>, String> {
    value.split(',').map(str::trim)
        .map(|p| if p.is_empty() { Err(format!("empty item in '{}'", value)) } else { Ok(p.to_string()) })
        .collect()
}

fn parse_args() -> Result<Args, String> {
    let mut journal = None;
    let mut entries: Option<Vec<String>> = None;
    let mut pages: Option<Vec<String>> = None;
    let mut svg = false;
    let mut pdf = false;
    let mut strict_glyphs = false;
    let mut answers = false;
    let mut check_locks = false;
    let mut check_gpu = false;
    let mut scale = 1.0;
    // Supersample by default: Darkly aliases brush marks thinner than about
    // a pixel into ragged edges. Measured on journal_entries' entry_18 against
    // a render at 6x, 3x has a fifth of the error of 1.2x, for 1.5x the render
    // time (2x has twice the error of 3x, at 0.8x the time; 4x half, at 1.3x).
    let mut supersample = None;
    // Defaults are found from the repository, not the working directory.
    let mut journals_dirs: Vec<String> = DEFAULT_JOURNALS_DIRS.iter().map(|dir| dir.to_string()).collect();
    let mut library_dir = DEFAULT_LIBRARY_DIR.to_string();
    let mut output_dir = None;
    let mut parchment = false;
    let mut stitch = None;
    let mut crop = None;
    let mut sheet = None;
    let mut run = None;
    let mut args = std::env::args().skip(1);
    while let Some(arg) = args.next() {
        match arg.as_str() {
            "--svg" => svg = true,
            "--pdf" => pdf = true,
            "--strict-glyphs" => strict_glyphs = true,
            "--answers" => answers = true,
            "--check-locks" => check_locks = true,
            "--check-gpu" => check_gpu = true,
            "--scale" => {
                let value = args.next().ok_or("--scale needs a value, e.g. --scale 0.25")?;
                scale = value.parse::<f32>().ok().filter(|s| *s > 0.0)
                    .ok_or(format!("invalid scale '{}'; expected a positive number", value))?;
            }
            "--supersample" => {
                let value = args.next().ok_or("--supersample needs a value, e.g. --supersample 2")?;
                supersample = Some(value.parse::<f32>().ok().filter(|k| *k >= 1.0)
                    .ok_or(format!("invalid supersample '{}'; expected a number >= 1, e.g. 1.5", value))?);
            }
            "--parchment" => parchment = true,
            "--stitch" => {
                let value = args.next().ok_or("--stitch needs how many pages to a stitch, e.g. --stitch 6, or entry, journal or rows")?;
                stitch = Some(value.parse::<publish::Stitch>().map_err(|err| format!("--{}", err))?);
            }
            "--crop" => {
                let value = args.next().ok_or("--crop needs a region, e.g. --crop 100,200,400,300")?;
                let numbers: Vec<f32> = value.split(',').map(|n| n.trim().parse::<f32>()).collect::<Result<_, _>>()
                    .map_err(|_| format!("--crop needs X,Y,W,H, four numbers, got '{}'", value))?;
                match numbers[..] {
                    [x, y, w, h] if w > 0.0 && h > 0.0 && [x, y, w, h].iter().all(|n| n.is_finite()) => crop = Some([x, y, w, h]),
                    _ => return Err(format!("--crop needs X,Y,W,H, four numbers, the width and height above 0, got '{}'", value)),
                }
            }
            "--sheet" => {
                let value = args.next().ok_or("--sheet needs how many pages across, e.g. --sheet 4")?;
                sheet = Some(value.parse::<usize>().ok().filter(|n| *n >= 1)
                    .ok_or_else(|| format!("--sheet needs a whole number of at least 1, got '{}'", value))?);
            }
            "--run" => {
                run = Some(args.next().ok_or("--run needs a script, e.g. --run try.rhai")?);
            }
            "--journals-dir" => {
                journals_dirs = vec![args.next().ok_or("--journals-dir needs a directory")?];
            }
            "--library" => {
                library_dir = args.next().ok_or("--library needs a directory")?;
            }
            "--output-dir" => {
                output_dir = Some(args.next().ok_or("--output-dir needs a directory")?);
            }
            "--entry" => {
                let value = args.next().ok_or("--entry needs an entry or list, e.g. --entry letter_1")?;
                entries.get_or_insert_with(Vec::new).extend(list(&value)?);
            }
            "--page" => {
                let value = args.next().ok_or("--page needs a page or list, e.g. --page 0,2 or --page maze")?;
                pages.get_or_insert_with(Vec::new).extend(list(&value)?);
            }
            flag if flag.starts_with("--") => return Err(format!("unknown option '{}'", flag)),
            name if journal.is_none() => journal = Some(name.to_string()),
            extra => return Err(format!("unexpected argument '{}'", extra)),
        }
    }
    if check_gpu && (journal.is_some() || check_locks) {
        return Err("--check-gpu only checks for a GPU, so it takes no journal or --check-locks".to_string());
    }
    if !check_gpu && !check_locks && journal.is_none() {
        return Err("missing journal name".to_string());
    }
    if check_locks && (entries.is_some() || pages.is_some()) {
        return Err("--check-locks checks lock and chain files, so it takes no --entry or --page".to_string());
    }
    if (check_locks || check_gpu) && answers {
        return Err("--answers writes an entry's answer key beside its renders, so it takes no --check-locks or --check-gpu".to_string());
    }
    if check_locks && (run.is_some() || crop.is_some() || sheet.is_some()) {
        return Err("--check-locks checks lock and chain files, so it takes no --run, --crop or --sheet".to_string());
    }
    if run.is_some() && entries.is_some() {
        return Err("--run runs a script instead of the journal's entries, so it takes no --entry".to_string());
    }
    if sheet.is_some() && (pdf || stitch.is_some()) {
        return Err("--sheet makes one image of the pages, so it takes no --pdf or --stitch".to_string());
    }
    if svg && (parchment || pdf || stitch.is_some() || supersample.is_some()) {
        return Err("--svg renders without Darkly, so it takes no --parchment, --pdf, --stitch or --supersample".to_string());
    }
    let supersample = supersample.unwrap_or(DEFAULT_SUPERSAMPLE);
    Ok(Args { strict_glyphs, answers, check_locks, check_gpu, journal, journals_dirs, library_dir, entries, pages, svg, scale, supersample, output_dir, parchment, pdf, stitch, crop, sheet, run })
}

fn main() {
    let args = parse_args().unwrap_or_else(|err| {
        eprintln!("error: {}\n\n{}", err, USAGE);
        std::process::exit(1);
    });
    let result = if args.check_gpu {
        darkly::check_gpu().map(|()| println!("ok   Darkly can render: there's a GPU"))
            .map_err(|err| format!("Darkly can't render, no GPU: {}", err))
    } else if args.check_locks {
        check_locks(&args)
    } else {
        run(&args)
    };
    if let Err(err) = result {
        eprintln!("error: {}", err);
        std::process::exit(1);
    }
}

/// The journal `name`: a directory in the first of `journals_dirs` that
/// has it, or, with a `/`, a path.
fn open_journal(name: &str, journals_dirs: &[String]) -> Result<Journal, String> {
    if name.contains('/') {
        let dir = std::path::PathBuf::from(name);
        if !dir.is_dir() {
            return Err(format!("no journal {}: {} isn't a directory", name, dir.display()));
        }
        return Journal::open(dir);
    }
    let dirs: Vec<_> = journals_dirs.iter().map(|dir| std::path::Path::new(dir).join(name)).collect();
    match dirs.iter().find(|dir| dir.is_dir()) {
        Some(dir) => Journal::open(dir),
        None => Err(format!("no journal {}: none of {} is a directory", name, dirs.iter().map(|dir| dir.display().to_string()).collect::<Vec<_>>().join(", "))),
    }
}

fn run(args: &Args) -> Result<(), String> {
    let started = std::time::Instant::now();
    let journal = open_journal(args.journal.as_deref().unwrap_or_default(), &args.journals_dirs)?;
    let journal_name = journal.name();
    for unlisted in journal.unlisted_entries() {
        eprintln!("warning: {} isn't in {}'s journal.json, so it isn't built", journal.entry_path(&unlisted).display(), journal_name);
    }
    let library = Resources::dir(&args.library_dir);
    for link in journal.missing_links() {
        eprintln!("warning: {}'s linked content {} isn't there", journal_name, link.display());
    }
    for path in journal.own_resources(library.clone()).overrides() {
        eprintln!("note: {}'s {} stands in for the library's", journal_name, path);
    }
    let entries = match &args.entries {
        _ if args.run.is_some() => {
            let path = std::path::Path::new(args.run.as_deref().unwrap_or_default());
            vec![path.file_stem().map(|s| s.to_string_lossy().into_owned()).ok_or_else(|| format!("--run {}: not a script's path", path.display()))?]
        }
        None => journal.manifest.entries.clone(),
        Some(entries) => {
            for entry in entries {
                if !journal.manifest.entries.contains(entry) {
                    return Err(format!("{} has no entry '{}'; entries: {}", journal_name, entry, journal.manifest.entries.join(", ")));
                }
            }
            entries.clone()
        }
    };
    // By default, NAME_output in the current directory, each entry's
    // directory emptied first.
    let default_output = args.output_dir.is_none();
    let output_dir = args.output_dir.clone().unwrap_or_else(|| format!("{}_output", journal_name));
    let mut renderer = if args.svg {
        Renderer::Svg
    } else {
        // One Darkly engine for the whole run; canvases resize it as needed.
        Renderer::Darkly(darkly::new_engine(1, 1))
    };
    let mut rendered = 0;
    let mut built = Vec::new();
    let mut failures = Vec::new();
    // Each entry's page images, for a stitch that joins entries.
    let mut images = Vec::new();
    let joined = format!("{}/{}", output_dir, journal_name);
    if default_output && args.entries.is_none() && args.pages.is_none() && args.run.is_none() {
        // An earlier run's stitch goes with the entries' directories.
        for ext in ["png", "pdf"] {
            let _ = std::fs::remove_file(format!("{}.{}", joined, ext));
        }
    }
    for entry_name in &entries {
        let result = std::panic::catch_unwind(std::panic::AssertUnwindSafe(|| {
            build_entry(args, &journal, &library, entry_name, &format!("{}/{}", output_dir, entry_name), default_output, &mut renderer)
        })).unwrap_or_else(|panic| Err(format!("{} crashed the build: {}", journal.entry_path(entry_name).display(), panic_message(&*panic))));
        match result {
            Ok((pages, drawn)) => {
                rendered += pages;
                images.push(drawn);
                built.push(entry_name.as_str());
            }
            // The others still render, and the run fails at the end, listing
            // these. Said now too, as the rest may take a while.
            Err(err) => {
                if entries.len() > 1 {
                    eprintln!("error: {}", err);
                }
                failures.push(format!("  {}: {}", entry_name, err));
            }
        }
    }
    if let Some(stitch) = args.stitch.filter(|stitch| stitch.joins_entries()) {
        write_joined(args, stitch, images, &joined, &journal.manifest.title)?;
        if !failures.is_empty() {
            eprintln!("warning: the stitch of {} is missing the entries that failed", journal_name);
        }
    }
    if !built.is_empty() {
        eprintln!("Rendered {} page{} of {} ({}) to {} in {}", rendered, if rendered == 1 { "" } else { "s" }, journal_name, built.join(", "), output_dir, clock(started.elapsed()));
    }
    if !failures.is_empty() {
        return Err(format!("{} of {} entries failed, so weren't rendered:\n{}", failures.len(), entries.len(), failures.join("\n")));
    }
    Ok(())
}

/// Write the pages of the entries built, each entry's `images`, as one image
/// (see `publish::joined`): `path`.png, or with --pdf, `path`.pdf, titled
/// `title`. Nothing's written if nothing was drawn.
fn write_joined(args: &Args, stitch: publish::Stitch, images: Vec<Vec<image::RgbaImage>>, path: &str, title: &str) -> Result<(), String> {
    let Some(image) = publish::joined(images, stitch) else { return Ok(()) };
    let path = format!("{}.{}", path, if args.pdf { "pdf" } else { "png" });
    let failed = |e: &dyn std::fmt::Display| format!("couldn't write {}: {}", path, e);
    if args.pdf {
        let mut pdf = PdfWriter::create(&path).map_err(|e| failed(&e))?;
        publish::add_pdf_page(&mut pdf, &image, args.scale).map_err(|e| failed(&e))?;
        pdf.finish(title).map_err(|e| failed(&e))?;
    } else {
        image.save(&path).map_err(|e| failed(&e))?;
    }
    println!("Wrote {}", path);
    Ok(())
}

/// What a panic said.
fn panic_message(panic: &(dyn std::any::Any + Send)) -> &str {
    panic.downcast_ref::<&str>().copied()
        .or_else(|| panic.downcast_ref::<String>().map(String::as_str))
        .unwrap_or("a panic")
}

/// What a run renders with: SVG on the CPU, which never touches Darkly or
/// the GPU, or Darkly.
enum Renderer {
    Svg,
    Darkly(darkly::DarklyEngine),
}

/// Build entry `entry_name` and render it into `output_dir`, returning how
/// many pages it rendered, and with a stitch that joins entries, their
/// images.
fn build_entry(args: &Args, journal: &Journal, library: &Resources, entry_name: &str, output_dir: &str, default_output: bool, renderer: &mut Renderer) -> Result<(usize, Vec<image::RgbaImage>), String> {
    // Each entry runs in an engine of its own: entries share resources,
    // not code.
    let mut engine = journal.engine(library.clone())?;
    let symd = engine.glyphsets().clone();
    let entry_path = match &args.run {
        Some(script) => script.clone(),
        None => journal.entry_path(entry_name).display().to_string(),
    };
    // A spinner while the script runs, which can take a while.
    let running = Rc::new(RefCell::new(Progress::new(&format!("Running {}", entry_name), 0)));
    let spinner = running.clone();
    engine.on_progress(move |ops| {
        if ops % 256 == 0 {
            spinner.borrow_mut().tick("");
        }
    });
    let entry = match &args.run {
        Some(script) => {
            let source = std::fs::read_to_string(script).map_err(|e| format!("couldn't read {}: {}", script, e))?;
            engine.build_entry(&source).map_err(|err| match err.line {
                Some(line) => format!("{}:{}: {}", script, line, err.message),
                None => format!("{}: {}", script, err.message),
            })
        }
        None => journal.build_entry(&mut engine, entry_name),
    };
    running.borrow_mut().finish();
    let mut entry = entry?;
    if let Some([x, y, w, h]) = args.crop {
        entry.crop(parry2d::math::Vec2::new(x, y), parry2d::math::Vec2::new(x + w, y + h));
    }
    check_missing_glyphs(&symd, args.strict_glyphs)?;
    if entry.page_count() == 0 {
        if args.run.is_some() {
            println!("ok   {} ran, and added no pages", entry_path);
            return Ok((0, Vec::new()));
        }
        return Err(format!("{} produced no pages; add them with journal_entry.add(page)", entry_path));
    }
    let empty = entry.empty_canvases();
    if !empty.is_empty() {
        eprintln!("warning: skipping {} empty canvas(es) in {}, with nothing drawn on them: {}", empty.len(), entry_name, empty.join(", "));
    }
    let pages: Option<Vec<usize>> = match &args.pages {
        None => None,
        Some(pages) => Some(pages.iter().map(|page| entry.page_index(page))
            .collect::<Result<_, _>>()
            .map_err(|err| format!("{} (in {})", err, entry_name))?),
    };
    if default_output && pages.is_none() {
        match std::fs::remove_dir_all(output_dir) {
            Err(e) if e.kind() != std::io::ErrorKind::NotFound => return Err(format!("couldn't clear {}: {}", output_dir, e)),
            _ => {}
        }
    }
    if pages.is_some() {
        // Rendering a subset: keep the other pages' existing output.
        std::fs::create_dir_all(output_dir).map_err(|e| format!("couldn't create {}: {}", output_dir, e))?;
    } else {
        prepare_output_dir(output_dir)?;
    }
    if args.answers {
        if let Some(markdown) = engine.answers_markdown() {
            let path = format!("{}/answers.md", output_dir);
            std::fs::write(&path, markdown).map_err(|e| format!("couldn't write {}: {}", path, e))?;
            println!("Wrote {}", path);
        }
    }
    let only = pages.as_deref();
    if let Some(columns) = args.sheet {
        let images: Vec<image::RgbaImage> = entry.selected_pages(only).filter_map(|(i, page)| match renderer {
            Renderer::Svg => publish::page_svg_image(page, i, args.scale),
            Renderer::Darkly(engine) => {
                let render = publish::Render { scale: args.scale, supersample: args.supersample, parchment: args.parchment };
                publish::page_image(page, &page.label(i), engine, &render)
            }
        }).collect();
        let gap = (24.0 * args.scale).round() as u32;
        let path = format!("{}/sheet.png", output_dir);
        std::fs::write(&path, publish::png_bytes(&publish::sheet(&images, columns, gap))?).map_err(|e| format!("couldn't write {}: {}", path, e))?;
        println!("Wrote {}", path);
        return Ok((images.len(), Vec::new()));
    }
    let mut images = Vec::new();
    match renderer {
        Renderer::Svg => publish::svgs(&entry, output_dir, args.scale, only)?,
        Renderer::Darkly(engine) => {
            let render = publish::Render { scale: args.scale, supersample: args.supersample, parchment: args.parchment };
            if args.pdf && args.stitch.is_some_and(publish::Stitch::joins_entries) {
                images = publish::drawn_pages(&entry, engine, &render, only)?;
                // Nothing of the entry's own is written, unless its answers.
                let _ = std::fs::remove_dir(output_dir);
            } else if args.pdf {
                let path = format!("{}/{}.pdf", output_dir, entry_name);
                let title = format!("{}: {}", journal.manifest.title, entry_name);
                publish::pdf(&entry, engine, &path, &title, &render, only, args.stitch)?;
                println!("Wrote {}", path);
            } else if render.parchment || args.stitch.is_some() {
                images = publish::page_images(&entry, engine, output_dir, &render, only, args.stitch)?;
            } else {
                publish::canvas_images(&entry, engine, output_dir, &render, only)?;
            }
        }
    }
    Ok((only.map_or(entry.page_count(), |pages| pages.len()), images))
}

/// Run every lock file's examples, then every chain file's, listing each
/// one's result: the library's, or with a journal, the journal's own.
fn check_locks(args: &Args) -> Result<(), String> {
    let library = Resources::dir(&args.library_dir);
    let (resources, own) = match &args.journal {
        None => (library, None),
        Some(name) => {
            let journal = open_journal(name, &args.journals_dirs)?;
            let resources = journal.resources(library);
            let mut locks = resources.locks.own_names().map_err(|e| e.to_string())?;
            locks.extend(resources.helpers.own_names().map_err(|e| e.to_string())?);
            let chains = resources.chains.own_names().map_err(|e| e.to_string())?;
            (resources, Some((journal.name(), locks, chains)))
        }
    };
    let library = Rc::new(LockLibrary::new(&resources));
    let (results, chains) = match &own {
        None => {
            let results = library.check_all()?;
            if results.is_empty() {
                return Err(format!("no lock files (*.rhai) in {}", resources.locks.root().display()));
            }
            (results, library.check_all_chains()?)
        }
        Some((_, locks, chains)) => (
            locks.iter().map(|name| (name.clone(), library.check_examples(name))).collect(),
            chains.iter().map(|name| (name.clone(), library.check_chain(name))).collect(),
        ),
    };
    if let Some((name, _, _)) = &own
        && results.is_empty() && chains.is_empty() {
        println!("--   {} has no lock or chain files of its own", name);
    }
    let mut failures = 0;
    for (name, result) in results.iter().chain(&chains) {
        match result {
            Ok(0) => println!("--   {:<24} no examples", name),
            Ok(n) => println!("ok   {:<24} {} example(s)", name, n),
            Err(err) => {
                failures += 1;
                println!("FAIL {:<24} {}", name, err);
            }
        }
    }
    // The journal's checks, each in an engine of its own.
    let mut checks = 0;
    if let Some(name) = &args.journal {
        let journal = open_journal(name, &args.journals_dirs)?;
        for check in journal.checks()? {
            checks += 1;
            match journal.run_check(Resources::dir(&args.library_dir), &check) {
                Ok(()) => println!("ok   {:<24} check", check),
                Err(err) => {
                    failures += 1;
                    println!("FAIL {:<24} {}", check, err);
                }
            }
        }
    }
    if failures > 0 {
        return Err(format!("{} of {} lock type(s), chain(s) and check(s) failed", failures, results.len() + chains.len() + checks));
    }
    Ok(())
}
